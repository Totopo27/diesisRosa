/*
    diesisRosa - Module: Voice Manager
    Controla la polifonía de forma segura:
    - Previene fugas de nodos (Voice leaks) con onFree y voice stealing.
    - Soporta motores FM (Truax N.F.), Hard-Sync y DX7 de 6 operadores.
    - Maneja pedal sustain (CC 64), pánico suave y pánico duro.
*/

var voiceManagerModule = (
    engine: nil,
    tuning: nil,
    presets: nil,
    dx7: nil,

    // Diccionario de voces activas mapeadas por canal y número de nota: "ch_nn" -> Synth
    activeVoices: IdentityDictionary.new,
    voiceOrder: List.new,
    maxVoices: 32,

    sustainPedal: false,
    sustainedKeys: IdentitySet.new,

    currentScaleKey: \tet31,
    currentScaleData: nil,
    currentPresetKey: \fmBell,

    octaveShift: 0, // En saltos de octava (factor 2 ** octaveShift)

    setup: { |self, engineMod, tuningMod, presetsMod, dx7Mod|
        self.engine = engineMod;
        self.tuning = tuningMod;
        self.presets = presetsMod;
        self.dx7 = dx7Mod;

        self.resetVoiceTracking;
        self.currentScaleKey = self.tuning.resolveKey(self.currentScaleKey);
        self.currentScaleData = self.tuning.getScale(self.currentScaleKey);

        if(self.engine.notNil) {
            self.engine[\onRebuild] = { self.resetVoiceTracking };
        };

        self;
    },

    resetVoiceTracking: { |self|
        self.activeVoices.clear;
        self.voiceOrder.clear;
        self.sustainedKeys.clear;
        self.sustainPedal = false;
    },

    setScale: { |self, scaleKey|
        var requested = scaleKey.asSymbol;
        if(self.tuning.hasScale(requested).not) {
            ("Advertencia: Escala '" ++ scaleKey ++ "' no encontrada. Usando tet12 por defecto.").warn;
        };
        self.currentScaleKey = self.tuning.resolveKey(requested);
        self.currentScaleData = self.tuning.getScale(self.currentScaleKey);
        ("Escala activa cambiada a: " ++ self.currentScaleKey).postln;
    },

    setPreset: { |self, presetKey|
        var requested = presetKey.asSymbol;
        if(self.presets.hasPreset(requested)) {
            self.currentPresetKey = requested;
            ("Preset activo cambiado a: " ++ self.currentPresetKey).postln;
        } {
            ("Advertencia: Preset '" ++ presetKey ++ "' no existe. Se mantiene '" ++ self.currentPresetKey ++ "'.").warn;
        };
    },

    setOctaveShift: { |self, oct|
        self.octaveShift = oct.asInteger;
        ("Transposición de octava: " ++ self.octaveShift).postln;
    },

    setParam: { |self, param, val|
        if(self.engine.notNil and: { self.engine.synthGroup.notNil }) {
            self.engine.synthGroup.set(param.asSymbol, val);
        };
    },

    setSustain: { |self, pressed|
        self.sustainPedal = pressed.asBoolean;
        if(self.sustainPedal.not) {
            self.sustainedKeys.asArray.do { |voiceKey|
                var synth = self.activeVoices[voiceKey];
                if(synth.notNil) {
                    synth.set(\gate, 0);
                    self.activeVoices[voiceKey] = nil;
                };
                self.voiceOrder.remove(voiceKey);
            };
            self.sustainedKeys.clear;
        };
    },

    // Disparo de nota polifónica segura (Voice Safe + Voice Stealing)
    noteOn: { |self, noteNumber, velocity = 100, channel = 0|
        var nn = noteNumber.asInteger;
        var vel = velocity.asFloat;
        var voiceKey = (channel.asString ++ "_" ++ nn.asString).asSymbol;
        var synth = nil;
        var fBase, fSynth, presetDict, presetEngine, synthName, presetArgs, synthArgs;
        var multOctave, cRatio, m1Ratio, ampVal;

        if(vel <= 0) {
            self.noteOff(nn, channel);
        } {
            if(self.currentScaleData.isNil or: { nn < 0 } or: { nn >= self.currentScaleData.size }) {
                ("Advertencia: Nota " ++ nn ++ " fuera de rango para escala " ++ self.currentScaleKey).warn;
            } {
                if(self.engine.isNil or: { self.engine.synthGroup.isNil }) {
                    "Advertencia: Motor de audio no iniciado; nota ignorada.".warn;
                } {
                    // 1. Evitar Voice Leaks: si ya había una voz sonando en esta misma tecla/canal, cerrarla
                    if(self.activeVoices[voiceKey].notNil) {
                        self.activeVoices[voiceKey].set(\gate, 0);
                        self.activeVoices[voiceKey] = nil;
                        self.voiceOrder.remove(voiceKey);
                        self.sustainedKeys.remove(voiceKey);
                    };

                    // 2. Límite de polifonía: robar la voz más antigua si se alcanza maxVoices
                    while { (self.activeVoices.size >= self.maxVoices) and: { self.voiceOrder.size > 0 } } {
                        var oldestKey = self.voiceOrder.removeAt(0);
                        var oldestSynth = self.activeVoices[oldestKey];
                        if(oldestSynth.notNil) {
                            oldestSynth.set(\gate, 0);
                            self.activeVoices[oldestKey] = nil;
                        };
                        self.sustainedKeys.remove(oldestKey);
                    };

                    // 3. Frecuencia microtonal y amplitud acotada
                    multOctave = 2.pow(self.octaveShift);
                    fBase = (self.currentScaleData.at(nn) * multOctave).clip(15.0, 18000.0);
                    ampVal = (vel.clip(0.0, 127.0) / 127.0).squared;

                    // 4. Despacho según motor del preset
                    presetDict = self.presets.getPreset(self.currentPresetKey);
                    presetEngine = presetDict[\engine] ? \fm;

                    case
                    { presetEngine == \dx7 } {
                        if(self.dx7.notNil) {
                            synthName = self.dx7.synthDefName(presetDict[\algorithm] ? 1);
                        } {
                            synthName = \fmVoice;
                        };
                        fSynth = fBase;
                    }
                    { presetEngine == \sync } {
                        synthName = \syncVoice;
                        fSynth = fBase;
                    }
                    {
                        cRatio = (presetDict[\c] ? 1).asFloat;
                        m1Ratio = (presetDict[\m1] ? 1).asFloat;
                        synthName = \fmVoice;
                        fSynth = self.engine.calcCarrierFreq(fBase, cRatio, m1Ratio);
                    };

                    presetArgs = self.presets.asArgsArray(self.currentPresetKey);

                    synthArgs = [
                        \out, self.engine.audioBus,
                        \gate, 1,
                        \f, fSynth,
                        \amp, ampVal
                    ] ++ presetArgs;

                    // 5. Instanciar el sinte y limpiar tracking al liberarse el nodo
                    synth = Synth.head(self.engine.synthGroup, synthName, synthArgs);
                    self.activeVoices[voiceKey] = synth;
                    self.voiceOrder.add(voiceKey);

                    synth.onFree({
                        if(self.activeVoices[voiceKey] === synth) {
                            self.activeVoices[voiceKey] = nil;
                            self.voiceOrder.remove(voiceKey);
                            self.sustainedKeys.remove(voiceKey);
                        };
                    });
                };
            };
        };

        synth;
    },

    // Liberación de nota polifónica segura (respeta pedal sustain)
    noteOff: { |self, noteNumber, channel = 0|
        var nn = noteNumber.asInteger;
        var voiceKey = (channel.asString ++ "_" ++ nn.asString).asSymbol;
        var synth = self.activeVoices[voiceKey];

        if(synth.notNil) {
            if(self.sustainPedal) {
                self.sustainedKeys.add(voiceKey);
            } {
                synth.set(\gate, 0); // Dispara la fase de release del envelope
                self.activeVoices[voiceKey] = nil;
                self.voiceOrder.remove(voiceKey);
                self.sustainedKeys.remove(voiceKey);
            };
        };
    },

    // Pánico Suave: envía gate 0 a todas las voces activas respetando el release
    panicSoft: { |self|
        if(self.engine.notNil and: { self.engine.synthGroup.notNil }) {
            self.engine.synthGroup.set(\gate, 0);
        };
        self.resetVoiceTracking;
        "Pánico Suave: todas las notas liberadas hacia fase release.".postln;
    },

    // Pánico Duro: destruye inmediatamente todos los sintes en el servidor
    panicHard: { |self|
        if(self.engine.notNil and: { self.engine.synthGroup.notNil }) {
            self.engine.synthGroup.freeAll;
        };
        self.resetVoiceTracking;
        "Pánico Duro: corte instantáneo de todos los sintes.".postln;
    },

    cleanup: { |self|
        self.resetVoiceTracking;
    }
);

voiceManagerModule;
