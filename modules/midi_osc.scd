/*
    diesisRosa - Module: MIDI & OSC Controller
    Mapea entradas MIDI (canales 0, 1, 2) y OSC (/mnote, /allnotesoff, etc.)
    despachando limpiamente al Voice Manager.
*/

var midiOscModule = (
    voiceManager: nil,
    oscDefs: List.new,
    midiDefs: List.new,

    setup: { |self, voiceMgr|
        self.voiceManager = voiceMgr;
        self.setupOSC;
        self.setupMIDI;
        self;
    },

    setupOSC: { |self|
        // Liberar listeners previos si existían
        self.cleanupOSC;

        // Nota OSC (/mnote [nota, velocidad/gate])
        self.oscDefs.add(
            OSCdef(\scMicro_note, { |msg|
                if(msg.size >= 3 and: { msg[1].notNil } and: { msg[2].notNil }) {
                    var noteNum = msg[1].asInteger;
                    var velOrGate = msg[2].asFloat;

                    if(velOrGate > 0) {
                        var vel = if(velOrGate <= 1.0) {
                            velOrGate * 127.0;
                        } {
                            velOrGate.clip(0.0, 127.0);
                        };
                        self.voiceManager.noteOn(noteNum, vel, \osc);
                    } {
                        self.voiceManager.noteOff(noteNum, \osc);
                    };
                } {
                    "Advertencia OSC /mnote: se esperan 2 argumentos [nota, velocidad].".warn;
                };
            }, '/mnote')
        );

        // Transposición de octava (/param/a/octave [entero])
        self.oscDefs.add(
            OSCdef(\scMicro_octave, { |msg|
                if(msg.size >= 2 and: { msg[1].notNil }) {
                    var oct = msg[1].asInteger;
                    self.voiceManager.setOctaveShift(oct);
                } {
                    "Advertencia OSC /param/a/octave: falta el argumento de octava.".warn;
                };
            }, '/param/a/octave')
        );

        // Cambio de escala microtonal vía OSC (/param/scale [nombre])
        self.oscDefs.add(
            OSCdef(\scMicro_scale, { |msg|
                if(msg.size >= 2 and: { msg[1].notNil }) {
                    var scaleKey = msg[1].asSymbol;
                    self.voiceManager.setScale(scaleKey);
                } {
                    "Advertencia OSC /param/scale: falta el nombre de escala.".warn;
                };
            }, '/param/scale')
        );

        // Cambio de preset FM vía OSC (/param/preset [nombre])
        self.oscDefs.add(
            OSCdef(\scMicro_preset, { |msg|
                if(msg.size >= 2 and: { msg[1].notNil }) {
                    var presetKey = msg[1].asSymbol;
                    self.voiceManager.setPreset(presetKey);
                } {
                    "Advertencia OSC /param/preset: falta el nombre de preset.".warn;
                };
            }, '/param/preset')
        );

        // Pánico suave y duro vía OSC
        self.oscDefs.add(
            OSCdef(\scMicro_panicSoft, {
                self.voiceManager.panicSoft;
            }, '/allnotesoff')
        );

        self.oscDefs.add(
            OSCdef(\scMicro_panicHard, {
                self.voiceManager.panicHard;
            }, '/allsoundoff')
        );

        "Receptores OSC configurados en puerto por defecto.".postln;
    },

    setupMIDI: { |self|
        self.cleanupMIDI;

        // Inicializar MIDI si no está conectado (protegido en entornos sin dispositivos)
        try {
            if(MIDIClient.initialized.not) {
                MIDIClient.init(verbose: false);
                MIDIIn.connectAll;
            };
        } { |err|
            ("Advertencia MIDI: " ++ err.errorString).warn;
        };

        // NoteOn para Canales 0, 1 y 2 con offset de teclado microtonal (0, 128, 256)
        self.midiDefs.add(
            MIDIdef.noteOn(\scMicro_midiOn, { |vel, nn, chan|
                var offset = case
                    { chan == 0 } { 0 }
                    { chan == 1 } { 128 }
                    { chan == 2 } { 256 }
                    { 0 };
                self.voiceManager.noteOn(nn + offset, vel, chan);
            }, chan: #[0, 1, 2])
        );

        // NoteOff para Canales 0, 1 y 2
        self.midiDefs.add(
            MIDIdef.noteOff(\scMicro_midiOff, { |vel, nn, chan|
                var offset = case
                    { chan == 0 } { 0 }
                    { chan == 1 } { 128 }
                    { chan == 2 } { 256 }
                    { 0 };
                self.voiceManager.noteOff(nn + offset, chan);
            }, chan: #[0, 1, 2])
        );

        // Control Change (CC 64 = Sustain, CC 120 = All Sound Off, CC 123 = All Notes Off)
        self.midiDefs.add(
            MIDIdef.cc(\scMicro_midiCC, { |val, num, chan|
                case
                { num == 64 } { self.voiceManager.setSustain(val >= 64) }
                { num == 123 } { self.voiceManager.panicSoft }
                { num == 120 } { self.voiceManager.panicHard };
            })
        );

        "Controladores MIDI enlazados (Canales 1, 2 y 3 para microtonalidad extendida).".postln;
    },

    cleanupOSC: { |self|
        self.oscDefs.do(_.free);
        self.oscDefs.clear;
    },

    cleanupMIDI: { |self|
        self.midiDefs.do(_.free);
        self.midiDefs.clear;
    },

    cleanup: { |self|
        self.cleanupOSC;
        self.cleanupMIDI;
    }
);

midiOscModule;
