/*
    diesisRosa - Module: DX7 Microtonal Engine
    Adaptación de la arquitectura clásica de 6 operadores de Yamaha DX7
    a la síntesis microtonal en SuperCollider estándar (sin requerir plugins externos).

    Referencias de diseño:
    - Chowning & Bristow (1986): "FM Theory & Applications".
    - Yamaha DX7 Operation Manual (32 Algorithms matrix & envelope rates).
    - Mads Kjeldgaard / Aziz Ege Gonul (DX7-Supercollider).
*/

var dx7Module = (
    // Definición canónica de los 32 algoritmos del DX7 (1-indexed).
    // Cada arista [src, dst] indica que el operador src modula al operador dst.
    algorithms: IdentityDictionary[
        1 -> (carriers: [1, 3], modulators: [[2, 1], [6, 6], [6, 5], [5, 4], [4, 3]]),
        2 -> (carriers: [1, 3], modulators: [[2, 1], [2, 2], [6, 5], [5, 4], [4, 3]]),
        3 -> (carriers: [1, 4], modulators: [[2, 1], [3, 2], [6, 6], [6, 5], [5, 4]]),
        4 -> (carriers: [1, 4], modulators: [[2, 1], [3, 2], [5, 4], [6, 5], [4, 6]]),
        5 -> (carriers: [1, 3, 5], modulators: [[2, 1], [4, 3], [6, 6], [6, 5]]),
        6 -> (carriers: [1, 3, 5], modulators: [[2, 1], [4, 3], [6, 5], [5, 6]]),
        7 -> (carriers: [1, 3], modulators: [[2, 1], [4, 3], [5, 3], [6, 6], [6, 5]]),
        8 -> (carriers: [1, 3], modulators: [[2, 1], [4, 3], [5, 3], [4, 4], [6, 5]]),
        9 -> (carriers: [1, 3], modulators: [[2, 1], [2, 2], [4, 3], [5, 3], [6, 5]]),
        10 -> (carriers: [1, 4], modulators: [[2, 1], [3, 2], [5, 4], [6, 4], [3, 3]]),
        11 -> (carriers: [1, 4], modulators: [[2, 1], [3, 2], [5, 4], [6, 4], [6, 6]]),
        12 -> (carriers: [1, 3], modulators: [[2, 1], [2, 2], [4, 3], [5, 3], [6, 3]]),
        13 -> (carriers: [1, 3], modulators: [[2, 1], [4, 3], [5, 3], [6, 3], [6, 6]]),
        14 -> (carriers: [1, 3], modulators: [[2, 1], [4, 3], [5, 4], [6, 4], [6, 6]]),
        15 -> (carriers: [1, 3], modulators: [[2, 1], [2, 2], [4, 3], [5, 4], [6, 4]]),
        16 -> (carriers: [1], modulators: [[2, 1], [3, 1], [5, 1], [4, 3], [6, 5], [6, 6]]),
        17 -> (carriers: [1], modulators: [[2, 1], [3, 1], [5, 1], [4, 3], [6, 5], [2, 2]]),
        18 -> (carriers: [1], modulators: [[2, 1], [3, 1], [4, 1], [5, 4], [6, 5], [3, 3]]),
        19 -> (carriers: [1, 4, 5], modulators: [[2, 1], [3, 2], [6, 4], [6, 5], [6, 6]]),
        20 -> (carriers: [1, 2, 4], modulators: [[3, 1], [3, 2], [3, 3], [5, 4], [6, 4]]),
        21 -> (carriers: [1, 2, 4, 5], modulators: [[3, 1], [3, 2], [3, 3], [6, 4], [6, 5]]),
        22 -> (carriers: [1, 3, 4, 5], modulators: [[2, 1], [6, 3], [6, 4], [6, 5], [6, 6]]),
        23 -> (carriers: [1, 2, 4, 5], modulators: [[3, 2], [6, 4], [6, 5], [6, 6]]),
        24 -> (carriers: [1, 2, 3, 4, 5], modulators: [[6, 3], [6, 4], [6, 5], [6, 6]]),
        25 -> (carriers: [1, 2, 3, 4, 5], modulators: [[6, 4], [6, 5], [6, 6]]),
        26 -> (carriers: [1, 2, 4], modulators: [[3, 2], [5, 4], [6, 4], [6, 6]]),
        27 -> (carriers: [1, 2, 4], modulators: [[3, 2], [3, 3], [5, 4], [6, 4]]),
        28 -> (carriers: [1, 3, 6], modulators: [[2, 1], [4, 3], [5, 4], [5, 5]]),
        29 -> (carriers: [1, 2, 3, 5], modulators: [[4, 3], [6, 5], [6, 6]]),
        30 -> (carriers: [1, 2, 3, 6], modulators: [[4, 3], [5, 4], [5, 5]]),
        31 -> (carriers: [1, 2, 3, 4, 5], modulators: [[6, 5], [6, 6]]),
        32 -> (carriers: [1, 2, 3, 4, 5, 6], modulators: [[6, 6]])
    ],

    listAlgorithms: { |self|
        (1..32);
    },

    getAlgorithm: { |self, num|
        self.algorithms[num.asInteger] ? self.algorithms[1];
    },

    synthDefName: { |self, algo = 1|
        (\dx7Alg ++ algo.asInteger.clip(1, 32)).asSymbol;
    },

    // Convierte tasas (rates 0-99) de envolvente DX7 a segundos de SuperCollider
    rateToSeconds: { |self, rate|
        var r = rate.clip(0, 99);
        (0.001 * (39600.0.pow((99 - r) / 99.0))).clip(0.001, 39.6);
    },

    // Convierte niveles (levels 0-99) de envolvente DX7 a amplitud lineal (0.0 a 1.0)
    levelToAmp: { |self, level|
        var l = level.clip(0, 99);
        if(l <= 0) { 0.0 } { ((l - 99) * 0.75).dbamp };
    },

    // Construye el SynthDef PM de 6 operadores para uno de los 32 algoritmos DX7
    buildSynthDef: { |self, algo = 1|
        var algNum = algo.asInteger.clip(1, 32);
        var algData = self.getAlgorithm(algNum);
        var carriers = algData[\carriers];
        var modEdges = algData[\modulators];
        var fbEdge = modEdges.detect({ |edge| edge[0] <= edge[1] });
        var fwdEdges = modEdges.select({ |edge| edge[0] > edge[1] });
        var defName = self.synthDefName(algNum);

        SynthDef(defName, {
            arg out = 0, amp = 1.0, gate = 1, f = 440.0, det = 1.0, feedback = 0.0,
            fVib = 5.0, aVib = 0.0, tVib = 0.0;

            var ratios, levels, detunes, attacks, decays, sustains, releases, curves;
            var maxFreq, vib, cFrec, opRaw, opEnvs, opAmps, fbSig, fbRad, fbSrc, fbDst;
            var sig, carrierDoneCount;

            ratios = NamedControl.kr(\ratios, #[1, 1, 1, 1, 1, 1]);
            levels = NamedControl.kr(\levels, #[99, 0, 0, 0, 0, 0]);
            detunes = NamedControl.kr(\detunes, #[0, 0, 0, 0, 0, 0]);
            attacks = NamedControl.kr(\attacks, #[0.005, 0.005, 0.005, 0.005, 0.005, 0.005]);
            decays = NamedControl.kr(\decays, #[1.0, 1.0, 1.0, 1.0, 1.0, 1.0]);
            sustains = NamedControl.kr(\sustains, #[0.5, 0.5, 0.5, 0.5, 0.5, 0.5]);
            releases = NamedControl.kr(\releases, #[0.5, 0.5, 0.5, 0.5, 0.5, 0.5]);
            curves = NamedControl.kr(\curves, #[-4, -4, -4, -4, -4, -4]);

            maxFreq = SampleRate.ir * 0.45;
            vib = LFTri.kr(fVib, mul: Line.kr(0, aVib, tVib.max(0.001)));
            cFrec = (f + (vib * det)).clip(10.0, maxFreq);

            opRaw = Array.newClear(6);
            opEnvs = Array.newClear(6);
            opAmps = Array.fill(6, { |idx|
                var lvl = levels[idx].clip(0.0, 99.0);
                (lvl > 0) * ((lvl - 99.0) * 0.75).dbamp;
            });

            if(fbEdge.notNil) {
                fbSrc = fbEdge[0];
                fbDst = fbEdge[1];
                fbSig = LocalIn.ar(1);
                fbRad = (feedback > 0) * (2.pow(feedback.clip(0.0, 7.0) - 7.0)) * pi;
            };

            // Evaluar operadores en orden topológico (6 -> 1)
            6.do { |step|
                var op = 6 - step;
                var idx = op - 1;
                var opFreq = ((cFrec * ratios[idx]) + detunes[idx]).clip(0.5, maxFreq);
                var incomingEdges = fwdEdges.select({ |edge| edge[1] == op });
                var phaseMod = 0.0;

                opEnvs[idx] = EnvGen.kr(
                    Env.adsr(
                        attacks[idx].max(0.001),
                        decays[idx].max(0.001),
                        sustains[idx].clip(0.0, 1.0),
                        releases[idx].max(0.001),
                        1.0,
                        curve: curves[idx]
                    ),
                    gate
                );

                incomingEdges.do { |edge|
                    var srcIdx = edge[0] - 1;
                    phaseMod = phaseMod + (opRaw[srcIdx] * opAmps[srcIdx] * 4pi);
                };

                if(fbEdge.notNil and: { op == fbDst }) {
                    phaseMod = phaseMod + (fbSig * fbRad);
                };

                opRaw[idx] = SinOsc.ar(opFreq, phaseMod.mod(2pi)) * opEnvs[idx];
            };

            if(fbEdge.notNil) {
                LocalOut.ar(opRaw[fbSrc - 1] * opAmps[fbSrc - 1]);
            };

            sig = Mix(carriers.collect({ |c| opRaw[c - 1] * opAmps[c - 1] })) / carriers.size.sqrt;

            carrierDoneCount = carriers.collect({ |c| Done.kr(opEnvs[c - 1]) }).sum;
            FreeSelf.kr(carrierDoneCount >= carriers.size);

            Out.ar(out, (sig * amp) ! 2);
        });
    },

    defineSynthDefs: { |self|
        (1..32).do({ |n| self.buildSynthDef(n).add });
        self;
    },

    // Genera parámetros de voz listos para sintetizar microtonalmente
    buildVoiceParams: { |self, algo = 1, fundamental = 440.0, ratios|
        var algData = self.getAlgorithm(algo);
        var opRatios = ratios ? [1, 1, 1, 1, 1, 1];
        var opFreqs = opRatios.collect({ |r| fundamental * r });

        (
            algorithm: algo,
            synthDef: self.synthDefName(algo),
            carriers: algData[\carriers],
            modulators: algData[\modulators],
            frequencies: opFreqs
        );
    }
);

dx7Module;
