# diesisRosa

[![Entorno: SuperCollider](https://img.shields.io/badge/Entorno-SuperCollider-6A1B9A.svg)](main.scd)
[![Síntesis: FM, Sync y DX7](https://img.shields.io/badge/S%C3%ADntesis-FM_%2F_Sync_%2F_DX7-00897B.svg)](#banco-de-sonido)
[![Control: MIDI y OSC](https://img.shields.io/badge/Control-MIDI_%2F_OSC-0288D1.svg)](#control-en-tiempo-real)
[![Demo: Escuchar](https://img.shields.io/badge/Demo-Escuchar-E65100.svg)](#una-octava-31-pasos)

diesisRosa es un sintetizador microtonal modular desarrollado en SuperCollider por [@Totopo27](https://github.com/Totopo27) y [@byrgould](https://github.com/byrgould). Permite tocar afinaciones históricas y experimentales con tres motores de sonido: FM de tres operadores, Hard-Sync y síntesis de seis operadores al estilo del Yamaha DX7.

**[Ver la interpretación desde el iPad ↗](https://drive.google.com/file/d/1O6NZUR5rrr3y1gzXmUSFbQm8aT2RF4Wt/view)** · **[Escuchar la comparación de afinaciones (WAV)](docs/media/tet12-tet31.wav?raw=true)**

### En vivo con Teclados Wilson

En el vídeo, el iPad es la superficie que se toca; diesisRosa es el instrumento que suena. Los teclados hexagonales se desarrollaron en colaboración con [@byrgould](https://github.com/byrgould) y corren en el navegador. El proyecto incluye un puente OSC para enviar las notas a SuperCollider en la computadora.

**Teclados Wilson:** [repositorio original de @byrgould](https://github.com/byrgould/Teclados-Wilson) · [fork de @Totopo27](https://github.com/Totopo27/Teclados-Wilson).

### Una octava, 31 pasos

[![Forma de onda de la grabación estéreo en SuperCollider: dos frases de cuatro notas con el preset fmBell, primero en tet12 y después en tet31.](docs/media/una-octava.png)](docs/media/tet12-tet31.wav?raw=true)

Las dos frases parten de **La = 440 Hz** y tienen el mismo ritmo, velocidad y timbre de campana. Escucha la **tercera nota**: en la primera frase sube un semitono (466,16 Hz); en la segunda sube un paso de 31 divisiones por octava (449,95 Hz). La cuarta nota vuelve a La. Esta grabación viene directamente de SuperCollider; no es el audio del vídeo.

### Del instrumento al patch de Max

El [caso FM de diesisRosa en Harmos](https://github.com/Totopo27/harmos#diesisrosa-de-supercollider-a-max) sigue la afinación `tet31` desde el código de SuperCollider hasta un patch polifónico abierto en Max. Es una adaptación del caso FM, no un port completo del sintetizador.

---

## Qué hace

El proyecto nació para superar la restricción de los doce semitonos del teclado convencional sin perder la estabilidad del sintetizador en vivo. En lugar de un archivo único con variables globales y disparadores manuales, el código corre dividido en módulos independientes: motor de audio (con recuperación ante `Cmd+.` vía `ServerTree`), motor DX7 de 6 operadores, tablas de cálculo de afinación, banco de timbres, gestor de polifonía (con *voice stealing* y pedal sustain CC 64) y receptores de control MIDI/OSC.

### Afinaciones disponibles

Cada escala calcula un arreglo de 384 posiciones de frecuencia para responder a tres canales MIDI contiguos (hasta 384 teclas mapeadas sin saltos):

- **tet12**: Temperamento igual estándar de 12 divisiones.
- **tet31, tet41, tet53**: Temperamentos iguales extendidos.
- **pitag53**: Escala pitagórica construida mediante 26 quintas y 26 cuartas acomodadas dentro de 53-EDO, con normalización de octava.
- **meantone31**: Mesotónico de un cuarto de coma (Aron) organizado en 31-EDO.
- **magic41**: Temperamento Mágico en 41 notas por ciclo usando el generador $3^{1/5}$.
- **partch**: Sistema de 43 tonos en justa entonación de Harry Partch con frecuencia base en Sol 0 (24.5 Hz).
- **dalessandro**: Afinación de Erv Wilson de 42 grados estrictamente ascendentes por octava (`∅4 = 256 Hz`, `C4 = 264 Hz`, `A4 = 440 Hz`).
- **centaur**: Escala de 12 grados de Kraig Grady en justa entonación (límite 7).

### Banco de sonido

Los timbres están definidos en diccionarios desacoplados según su motor (`\fm`, `\sync` o `\dx7`):

#### Timbres clásicos y Hard-Sync (`presets/default_presets.scd`)
- `\fmBell`: Campana inarmónica con proporciones de Chowning ($C:M_1:M_2 = 1 : 3.5 : 1.414$) y caída exponencial de brillo.
- `\fmBass`: Bajo sólido estilo TX81Z / LatelyBass con ataque percusivo rápido en el segundo modulador.
- `\fmElectricPiano`: Timbre de piano electromecánico con modulador agudo transitorio emulando la barra metálica.
- `\fmAtmospherePad`: Textura lenta con batimiento interno diseñada para acordes microtonales densos.
- `\fmHardLead`: Espectro cortante basado en armónicos impares ($1 : 3 : 5$).
- `\syncLead`: Lead de sincronía dura (`\syncVoice` con `SyncSaw`) y envolvente de barrido sobre el oscilador esclavo.

#### Timbres de investigación acústica (`presets/truax_presets.scd`)
Basados en las técnicas de Barry Truax (*Simon Fraser University* / *Handbook for Acoustic Ecology*):
- `\truaxGong2_5`: Gong inarmónico con espaciamiento de bandas laterales asimétrico ($2C$ y $M-2C$).
- `\truaxChime3_7`: Campana de vidrio en familia $3:7$ con componentes reflejados en contrafase.
- `\truaxHollowReed`: Caña hueca basada en armónicos impares ($1:2$), balanceada para terceras puras en mesotónico o Centaur.
- `\truaxFormantVocal`: Región formántica vocal usando el miembro desplazado $3:1$ de la familia armónica.
- `\truaxWaterDroplet`: Modulación en la frontera de los 20 Hz, transitando entre pulso de gotas y tono continuo.

#### Módulo y parches Yamaha DX7 (`modules/dx7.scd` y `presets/dx7_presets.scd`)
Basado en *Chowning & Bristow (1986)* y *DX7-Supercollider*. Implementa los 32 algoritmos canónicos de modulación de fase de 6 operadores (`\dx7Alg1`..`\dx7Alg32`) con feedback por bloque (`LocalIn`/`LocalOut`) adaptados a escalas microtonales:
- `\dx7EPIANO`: Recreación del sonido icónico E.PIANO 1 (ROM 1A, algoritmo 5) con ataque metálico en armónico 14x.
- `\dx7BASS1`: Bajo seco percusivo clásico del DX7 (algoritmo 1).
- `\dx7TUBBELLS`: Campanas tubulares sinfónicas con batimiento inarmónico (algoritmo 1).
- `\dx7MARIMBA`: Percusión de mazo de madera con decaimiento rápido (algoritmo 8).
- `\dx7BRASS1`: Sección de metales brillante de los años 80 (algoritmo 1).

### Preservación de la fundamental (Forma Normal de Truax)

Cuando un ratio $C:M$ no cumple la condición de Forma Normal ($M \ge 2C$ o $1:1$), las bandas laterales inferiores se reflejan por debajo del valor nominal del carrier, cambiando la nota que el oído percibe. `engine.scd` incorpora reducción modular $O(1)$ con tolerancia numérica para múltiplos decimales y preservación de portadora ante desafinaciones leves:

$$f_{\text{carrier}} = \frac{f_{\text{base}} \cdot |C|}{C_{\text{normal}}}$$

El gestor de voces recalcula la portadora necesaria de modo que la frecuencia fundamental escuchada coincida siempre con el grado exacto de la escala microtonal activa, acotada al rango seguro $[15, 18000]$ Hz.

---

## Arquitectura

```mermaid
flowchart TD
    subgraph Control ["Entradas de Control"]
        MIDI["MIDI In (Ch 1, 2, 3 y CC 64, 120, 123)"]
        OSC["OSC In (/mnote, /param, /allnotesoff)"]
    end

    subgraph MidiOsc ["modules/midi_osc.scd"]
        Router["Router MIDI/OSC (Offsets +0, +128, +256 | Canal \\osc aislado)"]
    end

    subgraph VoiceMgr ["modules/voice_manager.scd"]
        VM["Voice Manager (32 voces, Voice Stealing, onFree, Sustain CC 64)"]
    end

    subgraph Catalogs ["Catálogos y Bancos"]
        Tun["modules/tunings.scd (10 escalas de 384 Hz)"]
        Pre["modules/presets.scd (default, truax, dx7 y user_presets.scd)"]
        DX7["modules/dx7.scd (32 algoritmos DX7 de 6 operadores)"]
    end

    subgraph Engine ["modules/engine.scd"]
        TruaxMath["Forma Normal O(1) de Barry Truax"]
        SynthGrp["Synth Group (\\fmVoice, \\syncVoice, \\dx7Alg1..32)"]
        PrivBus["Bus Estéreo Privado"]
        MasterGrp["FX Group: \\masterStage (Sanitize + LeakDC + Limiter)"]
        Tree["ServerTree (Recuperación ante Cmd+.)"]
        AudioOut["Salida Audio Out.ar(0)"]
    end

    MIDI --> Router
    OSC --> Router
    Router --> VM
    VM --> Tun
    VM --> Pre
    Pre --> DX7
    VM --> TruaxMath
    TruaxMath --> SynthGrp
    DX7 --> SynthGrp
    SynthGrp --> PrivBus
    PrivBus --> MasterGrp
    MasterGrp --> AudioOut
    Tree -.-> SynthGrp
    Tree -.-> MasterGrp
```

## Estructura

```text
diesisRosa/
├── main.scd                        # Arranque sincronizado con s.waitForBoot
├── docs/
│   └── GUIDES.md                   # Guía de presets, afinaciones y referencia DSP
├── modules/
│   ├── engine.scd                  # SynthDefs (\fmVoice, \syncVoice, \masterStage), ServerTree y Forma Normal
│   ├── dx7.scd                     # Matriz de 32 algoritmos DX7 y SynthDefs de 6 operadores
│   ├── tunings.scd                 # Fórmulas y arreglos de las 10 afinaciones microtonales
│   ├── presets.scd                 # Carga, fallback y serialización de timbres
│   ├── voice_manager.scd           # Polifonía (32 voces, voice stealing, onFree, sustain CC 64)
│   └── midi_osc.scd                # Enrutamiento MIDI (ch 1, 2, 3) y OSC aislado del canal MIDI 0
├── presets/
│   ├── default_presets.scd         # Timbres FM clásicos y Hard-Sync
│   ├── truax_presets.scd           # Timbres de investigación acústica (Truax)
│   ├── dx7_presets.scd             # Parches de 6 operadores Yamaha DX7
│   ├── user_presets.example.scd    # Plantilla comentada para el banco personal del usuario
│   └── user_presets.scd            # (Opcional, ignorado en Git) Banco personal auto-cargable
├── tests/
│   └── run_tests.scd               # Suite automatizada de verificación en sclang
├── origen/                         # Script monolítico inicial de referencia
└── AUDIT_AND_DESIGN.md             # Diagnóstico técnico de la refactorización
```

Para crear tus propios timbres, añadir nuevas afinaciones o consultar las ecuaciones del motor DSP, revisa la [Guía de presets, afinaciones y DSP](docs/GUIDES.md).

---

## Cómo usarlo

1. Abre `main.scd` en SuperCollider IDE.
2. Ejecuta el bloque principal (`Ctrl+Enter` en Windows/Linux o `Cmd+Enter` en macOS).
3. El servidor arrancará, compilará los sintetizadores (FM, Hard-Sync, Master Stage y los 32 algoritmos DX7) y enlazará las entradas MIDI (canales 1–3 y CC 64/120/123) y OSC en el puerto `57120`.
4. Si presionas `Cmd+.` en SuperCollider, `ServerTree` reconstruye automáticamente los grupos y la etapa master (`LeakDC` + `Sanitize` + `Limiter`).

### Control en tiempo real

```supercollider
// Cambiar el timbre activo
~diesisRosa.setPreset(\fmElectricPiano);
~diesisRosa.setPreset(\dx7EPIANO);
~diesisRosa.setPreset(\syncLead);

// Cambiar el sistema de afinación
~diesisRosa.setTuning(\dalessandro);
~diesisRosa.setTuning(\tet31);
~diesisRosa.setTuning(\partch);

// Modulación en vivo sobre las voces activas
~diesisRosa.setParam(\i1, 3.5);

// Ajustar el nivel general de salida
~diesisRosa.setMasterVolume(0.2);

// Pánico suave (envía gate 0 a todas las voces activas) o duro (freeAll)
~diesisRosa.panic;
~diesisRosa.panicHard;

// Apagar el sintetizador y liberar grupos, buses y listeners
~diesisRosa.cleanup;
```

### Mensajes OSC admitidos

- `/mnote [nota, velocidad]`: Dispara o libera una voz (en canal aislado `\osc`, admite velocidad `0..127` o gate normalizado `0..1`).
- `/param/a/octave [entero]`: Transpone por octavas hacia arriba o hacia abajo.
- `/param/scale [nombre]`: Cambia la afinación activa (ej. `\tet41`).
- `/param/preset [nombre]`: Cambia el sonido activo (ej. `\fmBass`).
- `/allnotesoff`: Pánico suave respetando la curva de release.
- `/allsoundoff`: Pánico duro que destruye los nodos al instante.

### Pruebas automatizadas

Puedes verificar módulos, escalas, Forma Normal, los 32 algoritmos DX7, compilación de todos los `SynthDef` y contratos de presets ejecutando desde terminal:

```bash
sclang tests/run_tests.scd
```
