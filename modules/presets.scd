/*
    diesisRosa - Module: Presets
    Administra la carga, almacenamiento e interpolación de presets de síntesis FM y DX7.
*/

var moduleDir = if(thisProcess.nowExecutingPath.notNil) {
    thisProcess.nowExecutingPath.dirname;
} {
    File.getcwd;
};

var presetsModule = (
    bank: IdentityDictionary.new,
    defaultDir: moduleDir,

    setup: { |self, defaultPath|
        var path = defaultPath ? (self.defaultDir +/+ "../presets/default_presets.scd");
        if(File.exists(path)) {
            self.loadBankFromFile(path);
        };
        self;
    },

    loadBankFromFile: { |self, path|
        var loaded = path.load;
        if(loaded.isKindOf(Dictionary) or: { loaded.isKindOf(Event) }) {
            loaded.keysValuesDo { |k, v|
                self.bank[k.asSymbol] = v;
            };
            ("Banco de presets cargado exitosamente desde: " ++ path).postln;
        } {
            ("Error al cargar presets desde: " ++ path).warn;
        };
    },

    hasPreset: { |self, key|
        self.bank[key.asSymbol].notNil;
    },

    getPreset: { |self, key|
        var p = self.bank[key.asSymbol];
        if(p.isNil) {
            ("Advertencia: Preset '" ++ key ++ "' no existe en el banco.").warn;
            p = self.bank[\fmBell]
                ? if(self.bank.notEmpty) { self.bank.values.first } { nil }
                ? (name: "Fallback Sine", engine: \fm, c: 1, m1: 1, m2: 1, i1: 0, i2: 0);
        };
        p;
    },

    setPreset: { |self, key, dict|
        self.bank[key.asSymbol] = dict;
        ("Preset guardado: " ++ key).postln;
    },

    listPresets: { |self|
        self.bank.keys.asArray.sort;
    },

    // Convierte un preset a un array de argumentos apto para Synth / Node.set
    asArgsArray: { |self, presetKey|
        var preset = self.getPreset(presetKey);
        var args = List.new;
        preset.keysValuesDo { |param, val|
            if(#[\name, \engine, \algorithm].includes(param).not) {
                args.add(param);
                args.add(val);
            };
        };
        args.asArray;
    }
);

presetsModule;
