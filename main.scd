/*
    ===================================================================
    diesisRosa v2.0 - Sintetizador Microtonal Modular
    ===================================================================
    Punto de entrada principal.
    Carga todos los módulos bajo el principio de "Deep Modules" y
    sincroniza el arranque del servidor sin condiciones de carrera.

    Para ejecutar: Selecciona todo y pulsa Ctrl+Enter (o Cmd+Enter).
*/

(
var execPath = thisProcess.nowExecutingPath;
var baseDir = if(execPath.notNil) { execPath.dirname } { File.getcwd };

if(s.serverRunning.not) {
    s.options.numInputBusChannels = 0;
};

s.waitForBoot({
    "=================================================".postln;
    "  Iniciando diesisRosa v2.0 (Arquitectura Modular)...".postln;
    "=================================================".postln;

    // 1. Limpieza de entorno anterior si existiera
    if(~diesisRosa.notNil and: { ~diesisRosa[\cleanup].notNil }) {
        ~diesisRosa.cleanup;
    };

    // 2. Carga de submódulos desacoplados
    ~diesisRosa = ();
    ~diesisRosa.dir = baseDir;

    // Módulo de Afinaciones
    ~diesisRosa.tuning = (baseDir +/+ "modules/tunings.scd").load;

    // Módulo de Presets FM / Sync / DX7
    ~diesisRosa.presets = (baseDir +/+ "modules/presets.scd").load;
    ~diesisRosa.presets.setup(baseDir +/+ "presets/default_presets.scd");
    // Carga de presets adicionales basados en Barry Truax
    if(File.exists(baseDir +/+ "presets/truax_presets.scd")) {
        ~diesisRosa.presets.loadBankFromFile(baseDir +/+ "presets/truax_presets.scd");
    };
    // Carga de presets canónicos del Yamaha DX7
    if(File.exists(baseDir +/+ "presets/dx7_presets.scd")) {
        ~diesisRosa.presets.loadBankFromFile(baseDir +/+ "presets/dx7_presets.scd");
    };
    // Carga opcional de presets personales del usuario
    if(File.exists(baseDir +/+ "presets/user_presets.scd")) {
        ~diesisRosa.presets.loadBankFromFile(baseDir +/+ "presets/user_presets.scd");
    };

    // Módulo DX7 (32 Algoritmos y SynthDefs de 6 operadores)
    ~diesisRosa.dx7 = (baseDir +/+ "modules/dx7.scd").load;

    // Módulo de Audio Engine (SynthDefs, Buses, ServerTree, Master Stage)
    ~diesisRosa.engine = (baseDir +/+ "modules/engine.scd").load;
    ~diesisRosa.engine.setup(s, ~diesisRosa.dx7);

    // Módulo Gestor de Voces Polifónicas
    ~diesisRosa.voiceManager = (baseDir +/+ "modules/voice_manager.scd").load;
    ~diesisRosa.voiceManager.setup(
        ~diesisRosa.engine,
        ~diesisRosa.tuning,
        ~diesisRosa.presets,
        ~diesisRosa.dx7
    );

    // Módulo de Controladores (MIDI & OSC)
    ~diesisRosa.controller = (baseDir +/+ "modules/midi_osc.scd").load;
    ~diesisRosa.controller.setup(~diesisRosa.voiceManager);

    // 3. API Pública Simplificada (Interfaz Mínima y Profunda)
    ~diesisRosa.setTuning = { |self, scaleKey|
        self.voiceManager.setScale(scaleKey);
    };

    ~diesisRosa.setPreset = { |self, presetKey|
        self.voiceManager.setPreset(presetKey);
    };

    ~diesisRosa.setParam = { |self, param, val|
        self.voiceManager.setParam(param, val);
    };

    ~diesisRosa.setMasterVolume = { |self, vol|
        self.engine.setMasterVolume(vol);
    };

    ~diesisRosa.panic = { |self|
        self.voiceManager.panicSoft;
    };

    ~diesisRosa.panicHard = { |self|
        self.voiceManager.panicHard;
    };

    ~diesisRosa.cleanup = { |self|
        if(self.controller.notNil) { self.controller.cleanup };
        if(self.voiceManager.notNil) { self.voiceManager.cleanup };
        if(self.engine.notNil) { self.engine.cleanup };
        "diesisRosa detenido y recursos liberados.".postln;
    };

    // 4. Configuración inicial por defecto
    ~diesisRosa.setTuning(\dalessandro);
    ~diesisRosa.setPreset(\fmBell);
    ~diesisRosa.setMasterVolume(0.25);

    "-------------------------------------------------".postln;
    "  ¡diesisRosa v2.0 listo para tocar!".postln;
    "  Afinaciones disponibles: ".post;
    ~diesisRosa.tuning.listScales.postln;
    "  Presets disponibles: ".post;
    ~diesisRosa.presets.listPresets.postln;
    "-------------------------------------------------".postln;
});
)

/*
    ===================================================================
    GUÍA RÁPIDA DE COMANDOS EN VIVO (Live-Coding & Pruebas):
    ===================================================================

    // Cambiar de preset (FM clásico, Hard-Sync, Truax, Yamaha DX7):
    ~diesisRosa.setPreset(\fmBell);
    ~diesisRosa.setPreset(\fmBass);
    ~diesisRosa.setPreset(\fmElectricPiano);
    ~diesisRosa.setPreset(\fmAtmospherePad);
    ~diesisRosa.setPreset(\fmHardLead);
    ~diesisRosa.setPreset(\syncLead);
    ~diesisRosa.setPreset(\truaxGong2_5);
    ~diesisRosa.setPreset(\dx7EPIANO);
    ~diesisRosa.setPreset(\dx7BRASS1);

    // Modulación en vivo de parámetros de las voces activas:
    ~diesisRosa.setParam(\i1, 3.5);

    // Cambiar afinación microtonal:
    ~diesisRosa.setTuning(\tet31);
    ~diesisRosa.setTuning(\tet41);
    ~diesisRosa.setTuning(\tet53);
    ~diesisRosa.setTuning(\partch);
    ~diesisRosa.setTuning(\dalessandro);
    ~diesisRosa.setTuning(\meantone31);
    ~diesisRosa.setTuning(\centaur);
    ~diesisRosa.setTuning(\magic41);
    ~diesisRosa.setTuning(\pitag53);

    // Probar notas directamente desde código (Nota, Velocidad, Canal):
    ~diesisRosa.voiceManager.noteOn(170, 100, 0); // Dispara C4 = 264 Hz en D'Alessandro (∅4 = 256 Hz en 168)
    ~diesisRosa.voiceManager.noteOff(170, 0);      // Apaga la nota

    // Pánico (suave / duro):
    ~diesisRosa.panic;
    ~diesisRosa.panicHard;

    // Liberar sintetizador al terminar la sesión:
    ~diesisRosa.cleanup;
*/
