# Guías de Presets, Afinaciones y Motor DSP

Referencia práctica para extender **diesisRosa** con nuevos timbres, bancos personales y sistemas microtonales, junto con las ecuaciones reales implementadas en los motores de síntesis.

---

## Ruta rápida

| Objetivo | Dónde empezar | Verificación |
| :--- | :--- | :--- |
| Crear presets personales | Copiar [user_presets.example.scd](../presets/user_presets.example.scd) a `presets/user_presets.scd` | Reiniciar [main.scd](../main.scd) o recargar con `loadBankFromFile` |
| Probar variaciones en vivo | Clonar un preset con `.copy` o ajustar con `~diesisRosa.setParam` | Disparar nota vía MIDI/OSC o `~diesisRosa.voiceManager.noteOn` |
| Añadir una afinación nueva | Agregar un constructor de 384 Hz en [tunings.scd](../modules/tunings.scd) | Ejecutar `sclang tests/run_tests.scd` |

---

## 1. Guía de creación y modificación de presets

### Contrato de parámetros por motor

Los diccionarios de presets declaran su motor mediante la clave `engine` (`\fm`, `\sync` o `\dx7`). Las claves de metadatos (`\name`, `\engine`, `\algorithm`) se filtran automáticamente antes de enviar argumentos al servidor.

#### Motor FM de 3 operadores (`engine: \fm` → `\fmVoice`)

| Parámetro | Rango habitual | Descripción |
| :--- | :--- | :--- |
| `name` | String | Nombre descriptivo del timbre. |
| `engine` | `\fm` | Selecciona `\fmVoice` (opcional, valor por defecto). |
| `c`, `m1`, `m2` | 0.25 a 16.0 | Ratios de Portadora, Modulador 1 y Modulador 2 (todos *control-rate*). |
| `i1`, `i2` | 0.0 a 10.0 | Índices de modulación (`Mod1 -> Carrier`, `Mod2 -> Mod1`). |
| `cDt` | 0.0 a 1.0 s | Retardo inicial antes del ataque de la portadora. |
| `cAt`, `cDe`, `cSu`, `cRe` | s / 0..1 | Envolvente DADSR de amplitud de la portadora (`doneAction: 2`). |
| `cCurv` | -8 a +4 | Curvatura de la envolvente de portadora. |
| `m1At`, `m1De`, `m1Su`, `m1Re` | s / 0..1 | Envolvente ADSR dinámica de `Mod1`. |
| `m1Curv`, `m1Offset` | -8 a +4 / 0..1 | Curvatura y sesgo (*bias*) de la envolvente de `Mod1`. |
| `m2At`, `m2De`, `m2Su`, `m2Re` | s / 0..1 | Envolvente ADSR de transitorios de `Mod2`. |
| `m2Curv`, `m2Offset` | -8 a +4 / 0..1 | Curvatura y sesgo (*bias*) de la envolvente de `Mod2`. |
| `fVib`, `aVib`, `tVib` | Hz / amp / s | Frecuencia, profundidad y rampa de entrada del vibrato. |

#### Motores Hard-Sync (`\sync`) y Yamaha DX7 (`\dx7`)

- **Hard-Sync (`engine: \sync` → `\syncVoice`):** usa `c`, `slaveRatio`, `sweepAmt`, envolvente de barrido (`swAt`, `swDe`, `swSu`, `swRe`, `swCurv`), envolvente de portadora (`cDt..cCurv`) y vibrato (`fVib`, `aVib`, `tVib`). Ver `\syncLead` en [default_presets.scd](../presets/default_presets.scd).
- **Yamaha DX7 (`engine: \dx7` → `\dx7Alg1`..`\dx7Alg32`):** usa `algorithm` (`1..32`), `feedback` (`0..7`), vibrato (`fVib`, `aVib`, `tVib`) y arreglos de 6 elementos (`ratios`, `levels` `0..99`, `detunes`, `attacks`, `decays`, `sustains`, `releases`, `curves`). Ver ejemplos completos en [dx7_presets.scd](../presets/dx7_presets.scd).

---

### Flujo A: Clonar y modificar en memoria (sin alterar los bancos base)

```supercollider
(
var p = ~diesisRosa.presets.getPreset(\fmBass).copy;
p[\name] = "Bajo Afilado Personalizado";
p[\i1] = 5.2;
p[\cDe] = 1.1;
p[\m1At] = 0.02;

~diesisRosa.presets.setPreset(\miBajoAfilado, p);
~diesisRosa.setPreset(\miBajoAfilado);
)
```

### Flujo B: Edición en vivo (*live tweaking*)

Para modular voces ya sonando en el servidor se usa `setParam`, y para ajustar notas futuras se edita el diccionario en `presets.bank`:

```supercollider
// Modula en tiempo real las voces activas del grupo de síntesis
~diesisRosa.setParam(\i1, 6.2);
~diesisRosa.setParam(\m2, 3.0);

// Ajusta los valores por defecto para las próximas notas del preset
~diesisRosa.presets.bank[\fmBell][\i1] = 6.8;
~diesisRosa.presets.bank[\fmBell][\cRe] = 4.5;
```

### Flujo C: Banco de usuario persistente (`presets/user_presets.scd`)

1. Copia [user_presets.example.scd](../presets/user_presets.example.scd) a `presets/user_presets.scd` (excluido del repositorio en [.gitignore](../.gitignore)).
2. Define tus diccionarios usando las claves actuales (`engine: \fm`, `m2`, `i2`, `m2At..m2Curv`).
3. Al ejecutar [main.scd](../main.scd), el banco se carga automáticamente si existe.
4. Para recargarlo en caliente sin reiniciar el servidor:

```supercollider
~diesisRosa.presets.loadBankFromFile(~diesisRosa.dir +/+ "presets/user_presets.scd");
~diesisRosa.setPreset(\miLeadMicrotonal);
```

---

## 2. Guía para agregar sistemas de afinación

### Contrato del arreglo de 384 frecuencias

Tanto [voice_manager.scd](../modules/voice_manager.scd) como [midi_osc.scd](../modules/midi_osc.scd) esperan que cada escala sea un `Array` de **384 frecuencias en Hertz** estrictamente ascendentes:

| Índices del arreglo | Canal MIDI | Rango equivalente |
| :--- | :--- | :--- |
| `0 .. 127` | Canal 1 (`chan == 0`) | Registro grave a medio |
| `128 .. 255` | Canal 2 (`chan == 1`) | Registro medio a agudo |
| `256 .. 383` | Canal 3 (`chan == 2`) | Registro sobreagudo |

---

### Opción A: Registrar una escala temporal en tiempo de ejecución

```supercollider
(
var nDiv = 19;
var refFreq = 440.0;
var refNote = 95;
var step = 2.pow(1 / nDiv);

~diesisRosa.tuning.scales[\tet19] = Array.fill(384, { |i|
    refFreq * (step.pow(i - refNote));
});
)

~diesisRosa.setTuning(\tet19);
```

### Opción B: Agregar una escala permanente en `modules/tunings.scd`

1. Añade el método constructor en [tunings.scd](../modules/tunings.scd), aceptando `refFreq` cuando corresponda.
2. Registra la clave dentro de `buildAllScales` pasando `self.referenceFreq`:

```supercollider
build22TET: { |self, refFreq = 440.0, refNote = 110, total = 384|
    var stepRatio = 2.pow(1 / 22);
    Array.fill(total, { |i|
        refFreq * (stepRatio.pow(i - refNote));
    });
},

// Dentro de buildAllScales:
self.scales[\tet22] = self.build22TET(self.referenceFreq);
```

3. Verifica tamaño (`384`), monotonicidad y ancla ejecutando `sclang tests/run_tests.scd`.

---

### Plantillas matemáticas para nuevas afinaciones

#### 1. Temperamentos iguales (EDO / TET)

$$f(i) = f_{\text{ref}} \cdot 2^{\frac{i - \text{refNote}}{N}}$$

```supercollider
buildCustomEDO: { |self, nSteps = 24, refFreq = 440.0, refNote = 120, total = 384|
    var ratio = 2.pow(1 / nSteps);
    Array.fill(total, { |i|
        refFreq * (ratio.pow(i - refNote));
    });
}
```

#### 2. Justa entonación por razones puras

```supercollider
buildJustScale: { |self, ratios, f0 = 55.0, total = 384|
    var scaleSize = ratios.size;
    Array.fill(total, { |i|
        var degree = i % scaleSize;
        var octave = i div: scaleSize;
        f0 * ratios[degree] * (2 ** octave);
    });
}
```

#### 3. Escalas no-octava (ejemplo: Bohlen-Pierce sobre la tritava 3:1)

```supercollider
buildBohlenPierce: { |self, refFreq = 440.0, refNote = 100, total = 384|
    var step = 3.pow(1 / 13); // Divide la tritava (3:1) en 13 pasos iguales
    Array.fill(total, { |i|
        refFreq * (step.pow(i - refNote));
    });
}
```

#### 4. Conversión desde Cents / Scala (`.scl`)

> [!IMPORTANT]
> No incluyas `1200` al final de `centsList` cuando uses `i % scaleSize`: la octava siguiente ya la aporta `2 ** octave`. Incluir `0` y `1200` repetiría la tónica en cada cambio de octava y rompería la monotonicidad.

$$f_i = f_0 \cdot 2^{\frac{\text{cents}_i}{1200}}$$

```supercollider
buildFromCents: { |self, centsList, f0 = 65.4, total = 384|
    // Ejemplo de 9 grados por octava sin duplicar 1200 al final:
    // centsList = [0, 112, 204, 316, 498, 702, 814, 906, 1018]
    var scaleSize = centsList.size;
    Array.fill(total, { |i|
        var degree = i % scaleSize;
        var octave = i div: scaleSize;
        var factor = 2.pow(centsList[degree] / 1200.0);
        f0 * factor * (2 ** octave);
    });
}
```

---

## 3. Referencia del motor DSP

### Motor FM de 3 operadores en cascada (`\fmVoice`)

En [engine.scd](../modules/engine.scd), la cadena de modulación sigue la relación de desviación clásica de Chowning ($\Delta f = I \cdot f_{\text{mod}}$) con frecuencias acotadas bajo Nyquist ($f_{\max} = 0.45 f_s$):

1. **Frecuencias de operadores** (con vibrato $v(t) = \text{LFTri}(f_{\text{vib}}) \cdot a_{\text{vib}}(t)$):
   $$f_{\text{carrier}} = \text{clip}(f + v(t) \cdot \text{det},\ 10.0,\ 0.45 f_s)$$
   $$f_{m1} = \text{clip}\left(f_{\text{carrier}} \cdot \frac{m_1}{\max(|c|, 0.001)},\ 0.5,\ 0.45 f_s\right)$$
   $$f_{m2} = \text{clip}\left(f_{\text{carrier}} \cdot \frac{m_2}{\max(|c|, 0.001)},\ 0.5,\ 0.45 f_s\right)$$
2. **Modulación en cascada ($\text{Mod}_2 \rightarrow \text{Mod}_1 \rightarrow \text{Carrier}$):**
   $$M_2(t) = \sin(2\pi f_{m2} t) \cdot (f_{m2} \cdot i_2) \cdot \text{ADSR}_{m2}(t)$$
   $$M_1(t) = \sin(2\pi (f_{m1} + M_2(t)) t) \cdot (f_{m1} \cdot i_1) \cdot \text{ADSR}_{m1}(t)$$
   $$S(t) = \sin(2\pi (f_{\text{carrier}} + M_1(t)) t) \cdot \text{DADSR}_{c}(t)$$

### Forma Normal de Barry Truax ($O(1)$)

Para evitar que las bandas laterales reflejadas desplacen la altura percibida cuando $C:M$ no está en Forma Normal ($M \ge 2C$ o $1:1$), `toNormalForm` calcula el plegamiento modular simétrico en tiempo constante:

$$\text{rem} = |c| \bmod |m|, \qquad \text{folded} = \min(\text{rem},\ |m| - \text{rem})$$

- Si $\text{folded} \le \varepsilon$ (múltiplo exacto tolerando errores IEEE-754 como `0.3 : 0.1`): $C_{\text{normal}} = |m|$.
- Si $\text{folded} < 0.05 \cdot |c|$ (desafinación leve / batimiento como `1.0 : 1.001`): preserva $C_{\text{normal}} = |c|$.
- En el resto de casos: $C_{\text{normal}} = \text{folded}$.

El gestor de voces obtiene la frecuencia de portadora compensada y acotada al rango audible seguro:

$$f_{\text{carrier}} = \text{clip}\left(\frac{f_{\text{base}} \cdot |c|}{C_{\text{normal}}},\ 15.0,\ 18000.0\right)$$

### Motor Yamaha DX7 de 6 operadores (`\dx7Alg1`..`\dx7Alg32`)

Cada algoritmo en [dx7.scd](../modules/dx7.scd) compila su propio `SynthDef` mediante modulación de fase (`SinOsc.ar(opFreq, phaseMod.mod(2pi))`) evaluando los operadores en orden topológico (`6 -> 1`):

- **Curvas DX7:** `rateToSeconds` mapea tasas `0..99` de `39.6 s` a `0.001 s` exponencialmente; las amplitudes internas siguen escala en dB (`((lvl - 99) * 0.75).dbamp`).
- **Feedback por bloque:** las aristas `src <= dst` (tanto autofeedback `[n, n]` como bucles multi-operador en algoritmos `4` (`[4, 6]`) y `6` (`[5, 6]`)) se enrutan vía `LocalIn.ar(1)` / `LocalOut.ar`.
- **Mezcla y ciclo de vida:** los carriers se suman normalizados por $\sqrt{\text{carriers.size}}$ y `FreeSelf.kr` libera el nodo únicamente cuando todas las envolventes de los carriers completan su fase de *release*.
