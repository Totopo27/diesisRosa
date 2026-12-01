/*
    diesisRosa - Automated Verification Suite (sclang)
    Ejecutar con: sclang tests/run_tests.scd
*/

(
var testDir = thisProcess.nowExecutingPath.dirname;
var rootDir = testDir +/+ "..";
var passed = 0;
var failed = 0;

var assert = { |cond, msg|
    if(cond.asBoolean) {
        passed = passed + 1;
    } {
        failed = failed + 1;
        ("[FAIL] " ++ msg).postln;
    };
};

var assertApprox = { |actual, expected, tol = 1e-4, msg = ""|
    var diff = (actual - expected).abs;
    if(diff <= tol) {
        passed = passed + 1;
    } {
        failed = failed + 1;
        ("[FAIL] " ++ msg ++ " (esperado=" ++ expected ++ ", actual=" ++ actual ++ ", diff=" ++ diff ++ ")").postln;
    };
};

try {
    var tunings, presets, dx7, engine, vm, ctrl;
    var expectedScales, expectedPresets, dx7TargetControls;

    "=== diesisRosa Test Suite ===".postln;

    // -----------------------------------------------------------------
    // 1. Carga de módulos y bancos de presets
    // -----------------------------------------------------------------
    tunings = (rootDir +/+ "modules/tunings.scd").load;
    presets = (rootDir +/+ "modules/presets.scd").load;
    dx7 = (rootDir +/+ "modules/dx7.scd").load;
    engine = (rootDir +/+ "modules/engine.scd").load;
    vm = (rootDir +/+ "modules/voice_manager.scd").load;
    ctrl = (rootDir +/+ "modules/midi_osc.scd").load;

    assert.value(tunings.notNil, "tunings module loaded");
    assert.value(presets.notNil, "presets module loaded");
    assert.value(dx7.notNil, "dx7 module loaded");
    assert.value(engine.notNil, "engine module loaded");
    assert.value(vm.notNil, "voice_manager module loaded");
    assert.value(ctrl.notNil, "midi_osc module loaded");

    presets.setup(rootDir +/+ "presets/default_presets.scd");
    presets.loadBankFromFile(rootDir +/+ "presets/truax_presets.scd");
    presets.loadBankFromFile(rootDir +/+ "presets/dx7_presets.scd");

    expectedScales = #[\centaur, \dalessandro, \magic41, \meantone31, \partch, \pitag53, \tet12, \tet31, \tet41, \tet53];
    assert.value(tunings.listScales == expectedScales, "all 10 scales registered");

    expectedPresets = #[
        \dx7BASS1, \dx7BRASS1, \dx7EPIANO, \dx7MARIMBA, \dx7TUBBELLS,
        \fmAtmospherePad, \fmBass, \fmBell, \fmElectricPiano, \fmHardLead,
        \syncLead,
        \truaxChime3_7, \truaxFormantVocal, \truaxGong2_5, \truaxHollowReed, \truaxWaterDroplet
    ];
    assert.value(presets.listPresets == expectedPresets, "all 16 presets registered");
    assert.value(presets.getPreset(\nonExistentPreset).notNil, "getPreset fallback is never nil");
    "[PASS] 1. Carga de módulos y bancos".postln;

    // -----------------------------------------------------------------
    // 2. Integridad matemática de las 10 afinaciones
    // -----------------------------------------------------------------
    expectedScales.do { |scaleKey|
        var scale = tunings.getScale(scaleKey);
        var monotonic = true;
        assert.value(scale.size == 384, scaleKey.asString ++ " size == 384");
        (scale.size - 1).do { |i|
            if(scale[i] >= scale[i + 1]) {
                monotonic = false;
                ("[FAIL] " ++ scaleKey ++ " inversion at index " ++ i ++ ": " ++ scale[i] ++ " >= " ++ scale[i + 1]).postln;
            };
        };
        assert.value(monotonic, scaleKey.asString ++ " strictly ascending");
    };

    assertApprox.value(tunings.getScale(\tet12)[69], 440.0, 1e-4, "tet12[69] == 440");
    assertApprox.value(tunings.getScale(\tet31)[124], 440.0, 1e-4, "tet31[124] == 440");
    assertApprox.value(tunings.getScale(\tet41)[164], 440.0, 1e-4, "tet41[164] == 440");
    assertApprox.value(tunings.getScale(\tet53)[212], 440.0, 1e-4, "tet53[212] == 440");
    assertApprox.value(tunings.getScale(\pitag53)[212], 440.0, 1e-4, "pitag53[212] == 440");
    assertApprox.value(tunings.getScale(\meantone31)[124], 440.0, 1e-4, "meantone31[124] == 440");
    assertApprox.value(tunings.getScale(\centaur)[69], 440.0, 1e-4, "centaur[69] == 440");
    assertApprox.value(tunings.getScale(\dalessandro)[168], 256.0, 1e-4, "dalessandro[168] == 256");
    assertApprox.value(tunings.getScale(\dalessandro)[170], 264.0, 1e-4, "dalessandro[170] == 264");
    assertApprox.value(tunings.getScale(\dalessandro)[201], 440.0, 1e-4, "dalessandro[201] == 440");
    assertApprox.value(tunings.getScale(\partch)[0], 24.5, 1e-4, "partch[0] == 24.5");

    tunings.setup(432.0);
    assertApprox.value(tunings.getScale(\tet12)[69], 432.0, 1e-4, "referenceFreq 432 updates tet12");
    assertApprox.value(tunings.getScale(\pitag53)[212], 432.0, 1e-4, "referenceFreq 432 updates pitag53");
    assertApprox.value(tunings.getScale(\meantone31)[124], 432.0, 1e-4, "referenceFreq 432 updates meantone31");
    assertApprox.value(tunings.getScale(\centaur)[69], 432.0, 1e-4, "referenceFreq 432 updates centaur");
    tunings.setup(440.0);
    "[PASS] 2. Afinaciones y monotonicidad".postln;

    // -----------------------------------------------------------------
    // 3. Forma Normal de Barry Truax y estabilidad numérica
    // -----------------------------------------------------------------
    assertApprox.value(engine.calcCarrierFreq(440.0, 1, 1), 440.0, 1e-4, "Truax (1,1)");
    assertApprox.value(engine.calcCarrierFreq(440.0, 2, 1), 880.0, 1e-4, "Truax (2,1)");
    assertApprox.value(engine.calcCarrierFreq(440.0, 3, 1), 1320.0, 1e-4, "Truax (3,1)");
    assertApprox.value(engine.calcCarrierFreq(440.0, 3, 2), 1320.0, 1e-4, "Truax (3,2)");
    assertApprox.value(engine.calcCarrierFreq(440.0, 2, 5), 440.0, 1e-4, "Truax (2,5)");
    assertApprox.value(engine.calcCarrierFreq(440.0, 3, 7), 440.0, 1e-4, "Truax (3,7)");
    assertApprox.value(engine.calcCarrierFreq(440.0, 1, 1.4), 1100.0, 1e-4, "Truax (1,1.4)");
    assertApprox.value(engine.calcCarrierFreq(440.0, 0.3, 0.1), 1320.0, 1e-3, "Truax (0.3,0.1) float stability");
    assertApprox.value(engine.calcCarrierFreq(440.0, 1.5, 0.3), 2200.0, 1e-3, "Truax (1.5,0.3) float stability");
    assertApprox.value(engine.calcCarrierFreq(440.0, 1.0, 1.001), 440.0, 1e-4, "Truax (1.0,1.001) slight detune");
    assertApprox.value(engine.calcCarrierFreq(440.0, 25, 1), 11000.0, 1e-4, "Truax (25,1) beyond 20 iterations");
    assertApprox.value(engine.calcCarrierFreq(440.0, -3, 1), 1320.0, 1e-4, "Truax (-3,1) negative c");
    assertApprox.value(engine.calcCarrierFreq(440.0, 100, 1), 18000.0, 1e-4, "Truax post-clip max 18000");
    assertApprox.value(engine.calcCarrierFreq(5.0, 1, 1), 15.0, 1e-4, "Truax post-clip min 15");
    "[PASS] 3. Forma Normal de Barry Truax".postln;

    // -----------------------------------------------------------------
    // 4. Matriz de 32 algoritmos DX7 y curvas
    // -----------------------------------------------------------------
    assert.value(dx7.listAlgorithms == (1..32), "dx7 lists 1..32");
    (1..32).do { |algoNum|
        var alg = dx7.getAlgorithm(algoNum);
        var fbCount = 0;
        assert.value(alg.notNil, "alg " ++ algoNum ++ " exists");
        assert.value(alg[\carriers].size >= 1, "alg " ++ algoNum ++ " has carriers");
        alg[\carriers].do { |c|
            assert.value((c >= 1) and: { c <= 6 }, "alg " ++ algoNum ++ " valid carrier " ++ c);
        };
        alg[\modulators].do { |edge|
            var src = edge[0], dst = edge[1];
            assert.value((src >= 1) and: { src <= 6 } and: { dst >= 1 } and: { dst <= 6 }, "alg " ++ algoNum ++ " valid edge");
            if(src <= dst) {
                fbCount = fbCount + 1;
            };
        };
        assert.value(fbCount <= 1, "alg " ++ algoNum ++ " at most 1 feedback edge");
    };

    assert.value(dx7.getAlgorithm(4)[\modulators].includesEqual([6, 5]), "alg 4 has [6,5]");
    assert.value(dx7.getAlgorithm(4)[\modulators].includesEqual([4, 6]), "alg 4 has [4,6]");
    assert.value(dx7.getAlgorithm(4)[\modulators].includesEqual([6, 4]).not, "alg 4 lacks [6,4]");
    assert.value(dx7.getAlgorithm(4)[\modulators].includesEqual([6, 6]).not, "alg 4 lacks [6,6]");

    assert.value(dx7.getAlgorithm(6)[\modulators].includesEqual([5, 6]), "alg 6 has [5,6]");
    assert.value(dx7.getAlgorithm(6)[\modulators].includesEqual([5, 5]).not, "alg 6 lacks [5,5]");

    assert.value(dx7.getAlgorithm(10)[\modulators].includesEqual([3, 2]), "alg 10 has [3,2]");
    assert.value(dx7.getAlgorithm(10)[\modulators].includesEqual([3, 1]).not, "alg 10 lacks [3,1]");

    assert.value(dx7.getAlgorithm(11)[\modulators].includesEqual([3, 2]), "alg 11 has [3,2]");
    assert.value(dx7.getAlgorithm(11)[\modulators].includesEqual([3, 1]).not, "alg 11 lacks [3,1]");

    assert.value(dx7.getAlgorithm(18)[\modulators].includesEqual([3, 2]).not, "alg 18 lacks [3,2]");

    assert.value(dx7.getAlgorithm(24)[\modulators].includesEqual([6, 1]).not, "alg 24 lacks [6,1]");
    assert.value(dx7.getAlgorithm(24)[\modulators].includesEqual([6, 2]).not, "alg 24 lacks [6,2]");

    assertApprox.value(dx7.rateToSeconds(0), 39.6, 1e-2, "dx7 rate 0 == 39.6s");
    assertApprox.value(dx7.rateToSeconds(99), 0.001, 1e-4, "dx7 rate 99 == 0.001s");
    assertApprox.value(dx7.levelToAmp(0), 0.0, 1e-6, "dx7 level 0 == 0.0");
    assertApprox.value(dx7.levelToAmp(99), 1.0, 1e-6, "dx7 level 99 == 1.0");
    "[PASS] 4. Matriz DX7 (32 algoritmos)".postln;

    // -----------------------------------------------------------------
    // 5. Compilación de SynthDefs (.asBytes) y contratos de presets
    // -----------------------------------------------------------------
    engine.server = Server.default;
    engine.dx7 = dx7;
    engine.defineSynthDefs;

    ([\fmVoice, \syncVoice, \masterStage] ++ (1..32).collect({ |n| dx7.synthDefName(n) })).do { |defName|
        var desc = SynthDescLib.global[defName];
        var bytes;
        assert.value(desc.notNil, "SynthDesc exists: " ++ defName);
        if(desc.notNil) {
            bytes = desc.def.asBytes;
            assert.value(bytes.isKindOf(Int8Array) and: { bytes.size > 0 }, "SynthDef compiles to bytes: " ++ defName);
        };
    };

    expectedPresets.do { |presetKey|
        var p = presets.getPreset(presetKey);
        var pEngine = p[\engine] ? \fm;
        var targetDef = case
            { pEngine == \dx7 } { dx7.synthDefName(p[\algorithm] ? 1) }
            { pEngine == \sync } { \syncVoice }
            { \fmVoice };
        var desc = SynthDescLib.global[targetDef];
        var ctrlNames = desc.controls.collect({ |c| c.name.asSymbol }).asSet;
        var args = presets.asArgsArray(presetKey);
        var oscArgs = args.asOSCArgArray;

        assert.value(oscArgs.size >= args.size, "OSC args serialized for " ++ presetKey);
        (0, 2 .. (args.size - 2)).do { |idx|
            var paramName = args[idx].asSymbol;
            assert.value(ctrlNames.includes(paramName), "Preset " ++ presetKey ++ " param '" ++ paramName ++ "' accepted by " ++ targetDef);
        };
    };

    {
        var userPresets = (rootDir +/+ "modules/presets.scd").load;
        var fmCtrlNames = SynthDescLib.global[\fmVoice].controls.collect({ |c| c.name.asSymbol }).asSet;
        var exampleKeys = #[\miBajoSub, \miLeadMicrotonal, \miPadGalactico];

        userPresets.setup(rootDir +/+ "presets/user_presets.example.scd");
        assert.value(userPresets.listPresets == exampleKeys, "user_presets.example.scd loads all 3 example presets");
        exampleKeys.do { |presetKey|
            var args = userPresets.asArgsArray(presetKey);
            (0, 2 .. (args.size - 2)).do { |idx|
                var paramName = args[idx].asSymbol;
                assert.value(fmCtrlNames.includes(paramName), "Example preset " ++ presetKey ++ " param '" ++ paramName ++ "' accepted by fmVoice");
            };
        };
    }.value;
    "[PASS] 5. Compilación SynthDefs y contratos de presets".postln;

    // -----------------------------------------------------------------
    // 6. Voice Manager y Controlador MIDI/OSC (edge cases)
    // -----------------------------------------------------------------
    engine.audioBus = Bus.new(\audio, 16, 2, Server.default);
    engine.synthGroup = Group.basicNew(Server.default, 1000);
    vm.setup(engine, tunings, presets, dx7);
    ctrl.setup(vm);

    assert.value(vm.noteOn(-1, 100, 0).isNil, "negative note rejected");
    assert.value(vm.noteOn(384, 100, 0).isNil, "out-of-bounds note rejected");
    assert.value(vm.activeVoices.size == 0, "no voices after invalid noteOn");

    vm.setScale(\noExiste);
    assert.value(vm.currentScaleKey == \tet12, "invalid scale resolves to \tet12 without poisoning key");

    vm.setPreset(\fmBell);
    vm.setPreset(\noExistePreset);
    assert.value(vm.currentPresetKey == \fmBell, "invalid preset keeps existing preset");

    assert.value(vm.noteOn(60, 0, 0).isNil, "velocity 0 noteOn does not spawn voice");

    // Malformed OSC messages should not crash
    OSCdef(\scMicro_note).func.value(['/mnote', 60]);
    OSCdef(\scMicro_octave).func.value(['/param/a/octave']);
    OSCdef(\scMicro_scale).func.value(['/param/scale']);
    OSCdef(\scMicro_preset).func.value(['/param/preset']);
    assert.value(vm.activeVoices.size == 0, "malformed OSC safely ignored");

    // OSC vs MIDI ch 0 isolation
    OSCdef(\scMicro_note).func.value(['/mnote', 60, 1.0]);
    vm.noteOn(60, 100, 0);
    assert.value(vm.activeVoices.size == 2, "OSC and MIDI ch 0 voices do not collide");
    assert.value(vm.activeVoices[\osc_60].notNil and: { vm.activeVoices['0_60'].notNil }, "distinct keys osc_60 and 0_60");

    OSCdef(\scMicro_note).func.value(['/mnote', 60, 0.0]);
    assert.value(vm.activeVoices[\osc_60].isNil and: { vm.activeVoices['0_60'].notNil }, "OSC noteOff only frees osc_60");

    // MIDI channel filtering (only channels 0, 1, 2)
    assert.value(MIDIdef(\scMicro_midiOn).chan == #[0, 1, 2], "MIDI noteOn filters channels 0..2");
    assert.value(MIDIdef(\scMicro_midiOff).chan == #[0, 1, 2], "MIDI noteOff filters channels 0..2");

    // Sustain pedal (CC 64)
    vm.setSustain(true);
    vm.noteOff(60, 0);
    assert.value(vm.activeVoices['0_60'].notNil and: { vm.sustainedKeys.includes('0_60') }, "noteOff held while sustain active");
    vm.setSustain(false);
    assert.value(vm.activeVoices['0_60'].isNil and: { vm.sustainedKeys.isEmpty }, "sustain release frees held voices");

    // Voice stealing at maxVoices = 32
    35.do { |nn| vm.noteOn(nn, 100, 0) };
    assert.value(vm.activeVoices.size == 32, "voice stealing caps polyphony at 32");
    assert.value(vm.activeVoices['0_0'].isNil and: { vm.activeVoices['0_34'].notNil }, "oldest voices stolen, newest preserved");

    // ServerTree rebuild callback clears tracked voices
    engine[\onRebuild].value;
    assert.value(vm.activeVoices.isEmpty and: { vm.voiceOrder.isEmpty }, "onRebuild clears stale voice tracking");

    // Cleanup
    ctrl.cleanup;
    vm.cleanup;
    engine.synthGroup = nil;
    engine.audioBus = nil;
    engine.cleanup;
    assert.value(ctrl.oscDefs.isEmpty and: { ctrl.midiDefs.isEmpty }, "controller cleanup empties def lists");
    "[PASS] 6. Voice Manager y MIDI/OSC".postln;

    "---------------------------------".postln;
    ("RESULTADO: " ++ passed ++ " passed, " ++ failed ++ " failed").postln;
    if(failed > 0) { 1.exit } { 0.exit };
} { |err|
    ("EXCEPCIÓN EN TESTS: " ++ err.errorString).postln;
    err.reportError;
    1.exit;
};
)
