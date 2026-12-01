/*
    diesisRosa - Module: Engine
    Define los SynthDefs del sintetizador (\fmVoice, \syncVoice, \masterStage y \dx7Alg1..32),
    gestiona buses de audio privados, recuperación ante Cmd+. (ServerTree) y grupos de ejecución.
    Incorpora la teoría de Forma Normal (N.F.) de Barry Truax para
    preservar la frecuencia fundamental acústica ante cualquier ratio C:M.
*/

var engineModule = (
    server: nil,
    dx7: nil,
    audioBus: nil,
    synthGroup: nil,
    fxGroup: nil,
    masterSynth: nil,
    masterVolume: 0.25,
    treeFunc: nil,
    onRebuild: nil,

    setup: { |self, srv, dx7Mod|
        self.server = srv ? Server.default;
        self.dx7 = dx7Mod;
        self.defineSynthDefs;
        self.server.sync; // Espera a que los SynthDefs estén compilados y añadidos al servidor
        self.setupAudioGraph;
        self;
    },

    /*
        Función matemática O(1) de Forma Normal de Barry Truax:
        Para un ratio C:M, verifica si el Carrier es la fundamental percibida (M >= 2C o 1:1).
        Usa reducción modular simétrica y tolerancia numérica para evitar explosiones
        de coma flotante o desviaciones por desafinación leve.
        Retorna [normalC, normalM].
    */
    toNormalForm: { |self, c = 1, m = 1|
        var curC = c.abs.max(0.001);
        var curM = m.abs.max(0.001);
        var eps = 1e-6 * curC.max(curM);
        var rem = curC % curM;
        var folded = if(rem > (curM * 0.5)) { curM - rem } { rem };
        var normalC = case
            { folded <= eps } { curM }          // Múltiplo exacto: fundamental = M
            { folded < (0.05 * curC) } { curC } // Desafinación leve / batimiento: preservar portadora
            { folded };
        [normalC, curM];
    },

    /*
        Calcula la frecuencia del carrier necesaria para que la nota fundamental
        escuchada coincida exactamente con la afinación microtonal requerida (f).
        Fórmula de Truax: fCarrier = (fFundamental * |C|) / NormalFormC
    */
    calcCarrierFreq: { |self, fFundamental = 220.0, c = 1, m = 1|
        var absC = c.abs.max(0.001);
        var nf = self.toNormalForm(absC, m);
        var normalC = nf[0].max(0.001);
        ((fFundamental.abs * absC) / normalC).clip(15.0, 18000.0);
    },

    defineSynthDefs: { |self|
        // 1. Motor FM de 2 moduladores en cascada con preservación de fundamental
        SynthDef(\fmVoice, {
            arg out = 0, amp = 1.0, gate = 1,
            f = 220, det = 1,

            // Ratios de frecuencia (Carrier, Mod1, Mod2)
            c = 1, m1 = 1, m2 = 1,

            // Índices de modulación
            i1 = 0, // Mod1 -> Carrier
            i2 = 0, // Mod2 -> Mod1

            // Vibrato
            fVib = 5, aVib = 0, tVib = 0,

            // Envolvente Mod2 (ADSR)
            m2At = 0, m2De = 0, m2Su = 1, m2Re = 0, m2Curv = 0, m2Offset = 0,

            // Envolvente Mod1 (ADSR)
            m1At = 0, m1De = 0, m1Su = 1, m1Re = 0, m1Curv = 0, m1Offset = 0,

            // Envolvente Carrier (DADSR)
            cDt = 0, cAt = 0.01, cDe = 0.3, cSu = 0.5, cRe = 1.0, cCurv = -2;

            var maxFreq, safeC, m2Env, m1Env, cEnv, vib, cFrec, m1Ratio, m2Ratio;
            var m1Frec, m2Frec, m1Amp, m2Amp, m2Sig, sig;

            maxFreq = SampleRate.ir * 0.45;
            // Salvaguarda matemática contra división por cero
            safeC = c.abs.max(0.001);

            // Envolventes
            m2Env = EnvGen.kr(
                Env.adsr(m2At, m2De, m2Su, m2Re, 1.0, curve: m2Curv, bias: m2Offset),
                gate
            );

            m1Env = EnvGen.kr(
                Env.adsr(m1At, m1De, m1Su, m1Re, 1.0, curve: m1Curv, bias: m1Offset),
                gate
            );

            cEnv = EnvGen.kr(
                Env.dadsr(cDt, cAt, cDe, cSu, cRe, curve: cCurv),
                gate,
                doneAction: 2 // Libera el nodo automáticamente en el servidor
            );

            // Vibrato
            vib = LFTri.kr(fVib, mul: Line.kr(0, aVib, tVib.max(0.001)));
            cFrec = (f + (vib * det)).clip(10.0, maxFreq);

            // Ratios y frecuencias acotadas bajo Nyquist
            m1Ratio = m1 / safeC;
            m2Ratio = m2 / safeC;

            m1Frec = (cFrec * m1Ratio).clip(0.5, maxFreq);
            m2Frec = (cFrec * m2Ratio).clip(0.5, maxFreq);

            // Desviación FM clásica de Chowning: Δf = I * f_mod
            m1Amp = m1Frec * i1;
            m2Amp = m2Frec * i2;

            // Síntesis FM en cascada: Mod2 -> Mod1 -> Carrier
            m2Sig = SinOsc.ar(m2Frec) * m2Amp * m2Env;

            sig = SinOsc.ar(
                cFrec + (
                    SinOsc.ar(m1Frec + m2Sig) * m1Amp * m1Env
                )
            ) * cEnv;

            // Salida con control de amplitud (se envía al bus de efectos/master)
            Out.ar(out, (sig * amp) ! 2);
        }).add;

        // 2. Motor Hard-Sync
        SynthDef(\syncVoice, {
            arg out = 0, amp = 1.0, gate = 1,
            f = 220, det = 1,
            c = 1, slaveRatio = 2, sweepAmt = 1000,
            fVib = 5, aVib = 0, tVib = 0,
            swAt = 0.01, swDe = 0.5, swSu = 0, swRe = 1, swCurv = -4,
            cDt = 0, cAt = 0.01, cDe = 0.3, cSu = 0.5, cRe = 1, cCurv = -2;

            var maxFreq, sweepEnv, cEnv, vib, masterFreq, slaveFreq, sig;

            maxFreq = SampleRate.ir * 0.45;
            sweepEnv = EnvGen.kr(Env.adsr(swAt, swDe, swSu, swRe, curve: swCurv), gate);
            cEnv = EnvGen.kr(Env.dadsr(cDt, cAt, cDe, cSu, cRe, curve: cCurv), gate, doneAction: 2);

            vib = LFTri.kr(fVib, mul: Line.kr(0, aVib, tVib.max(0.001)));
            masterFreq = ((f + (vib * det)) * c).clip(10.0, maxFreq);
            slaveFreq = ((masterFreq * slaveRatio) + (sweepEnv * sweepAmt)).clip(10.0, maxFreq);

            sig = SyncSaw.ar(masterFreq, slaveFreq) * cEnv;

            Out.ar(out, (sig * amp) ! 2);
        }).add;

        // 3. Master Limiter & Output Stage (Previene DC, NaNs y clipping digital)
        SynthDef(\masterStage, {
            arg inBus = 0, outBus = 0, masterVol = 0.25;
            var inSig, cleanSig, limitedSig;

            inSig = In.ar(inBus, 2);
            cleanSig = LeakDC.ar(Sanitize.ar(inSig));
            limitedSig = Limiter.ar(cleanSig * masterVol, level: 0.95, dur: 0.01);
            Out.ar(outBus, limitedSig);
        }).add;

        // 4. SynthDefs DX7 de 6 operadores (32 algoritmos)
        if(self.dx7.notNil) {
            self.dx7.defineSynthDefs;
        };
    },

    buildNodes: { |self|
        if(self.server.notNil and: { self.server.serverRunning } and: { self.audioBus.notNil }) {
            self.synthGroup = Group.new(self.server, \addToHead);
            self.fxGroup = Group.after(self.synthGroup);

            self.masterSynth = Synth.tail(self.fxGroup, \masterStage, [
                \inBus, self.audioBus,
                \outBus, 0,
                \masterVol, self.masterVolume
            ]);
        };
    },

    setupAudioGraph: { |self|
        if(self.server.notNil and: { self.server.serverRunning }) {
            var rebuildHook = {
                self.buildNodes;
                if(self[\onRebuild].notNil) {
                    self[\onRebuild].value;
                };
            };
            self.cleanup;
            self.audioBus = Bus.audio(self.server, 2);
            self[\treeFunc] = rebuildHook;
            ServerTree.add(rebuildHook, self.server);
            self.buildNodes;
        };
    },

    setMasterVolume: { |self, vol|
        self.masterVolume = vol.clip(0.0, 1.0);
        if(self.masterSynth.notNil) {
            self.masterSynth.set(\masterVol, self.masterVolume);
        };
    },

    cleanup: { |self|
        var func = self[\treeFunc];
        if(func.notNil and: { self.server.notNil }) {
            ServerTree.remove(func, self.server);
            self[\treeFunc] = nil;
        };
        if(self.masterSynth.notNil) {
            self.masterSynth.free;
            self.masterSynth = nil;
        };
        if(self.synthGroup.notNil) {
            self.synthGroup.free;
            self.synthGroup = nil;
        };
        if(self.fxGroup.notNil) {
            self.fxGroup.free;
            self.fxGroup = nil;
        };
        if(self.audioBus.notNil) {
            self.audioBus.free;
            self.audioBus = nil;
        };
    }
);

engineModule;
