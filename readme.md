*<div align="right"> Vikram Procter | Nov 14, 2026 </div>*

# Merry Microfarad (TWNKL-100µ) - README

<img src="./pics/" width="100%" alt="Finished Project">

*Silent Night, Holy Night, Low Quiescent Current*

A Christmas ornament powered by Christmas spirit and photons. By harvesting energy from lights around, a small capacitor bank is charged enough to produce a twinkle by releasing the energy into some LEDs. Once the cap bank is drained again the cycle repeats charging the bank again till charged enough for the next twinkle.

**Contents:**
[Project Overview](#project-overview) ·
[TWNKL-100µ Board](#twnkl-100µ-board) ·
[Custom Dev Board (TWNKL-DEV)](#custom-dev-board-twnkl-dev) ·
[Future Ideas](#future-ideas) ·
[Test Plan](#test-plan) ·
[References](#references)

> **Status:** Design phase. Numbers marked *(model)* are estimates from datasheets and a spectral model, and must be confirmed with the dev board. Numbers marked *(datasheet)* come straight from manufacturer documents.

---

## Project Overview

### General explanation

There are no batteries, no USB and no switch on the ornament. Four small monocrystalline solar cells in series act as a **current source** that slowly fills a ~100 µF ceramic capacitor bank. A nanopower comparator watches the bank voltage. When the bank reaches $V_{hi} \approx 3.3\ \text{V}$, the comparator dumps the bank through one LED until it falls to $V_{lo} \approx 2.7\ \text{V}$. Then it lets go and the bank refills. A CMOS decade counter advances after every flash, so each twinkle lands on a different LED.

```mermaid
flowchart LR
    L((Room light)) --> PV[4× KXOB25-05X3F<br/>in series]
    PV -->|"I_sc ≈ 3–30 µA"| C[(100 µF<br/>MLCC bank)]
    C --> CMP[MAX9117<br/>comparator + 1.252 V ref<br/>with hysteresis]
    CMP -->|FLASH| DUMP[Dump MOSFET]
    CMP -->|end of flash| CNT[74HC4017<br/>decade counter]
    CNT -->|Q0…Q9| SEL[LED select MOSFETs]
    C --> LEDS[10× green InGaN LEDs]
    LEDS --> SEL --> DUMP --> GND((GND))
```

The ornament never "turns on" in a conventional sense. It is a relaxation oscillator whose frequency is set by how much light falls on it:

$$
T_{flash} = \frac{C\,\Delta V}{I_{sc} - I_q}
$$

where $C\,\Delta V$ is the charge released per flash, $I_{sc}$ is the solar string current and $I_q$ is the total standby current of everything hanging off the bank.

### Parts list (key parts)

| Function | Part | Qty | Notes |
|---|---|---|---|
| Solar cells | [ANYSOLAR **KXOB25-05X3F-TR**](https://www.digikey.ca/en/products/detail/anysolar-ltd/KXOB25-05X3F-TR/9990478) | 4 (front face only) | 23 × 8 mm SMD, 3 cells inside, 2.07 V / 19.5 mA at 1 sun |
| Storage | 100 µF X5R/X7R MLCC, ≥6.3 V | 2–3 in parallel | Buy for the *effective* capacitance at 3 V (DC-bias derating) |
| Comparator | Analog Devices / [Maxim **MAX9117**](https://www.digikey.ca/en/products/detail/analog-devices-inc-maxim-integrated/MAX9117EXK-T/1498181) | 1 | 600 nA, internal 1.252 V reference, push-pull out, works from 1.6 V |
| Comparator (low-Iq option) | TI **TLV3691** | 1 | 75 nA typ, 0.9–6.5 V, needs an external reference |
| Counter | [**74HC4017**](https://www.digikey.ca/en/products/detail/nexperia-usa-inc/74HC4017D-Q100J/4475730) (or CD4017B) | 1 | 10 decoded outputs, one per LED |
| Switches | [Toshiba **SSM3K56FS,LF**](https://www.digikey.ca/en/products/detail/toshiba-semiconductor-and-storage/SSM3K56FS-LF/3863603) (SOT-416 / SC-75) | 11 | 1 dump + 10 LED select. $V_{GS(th)}$ 0.4–1.0 V, $R_{DS(on)}$ rated down to 1.5 V gate drive. Alt: Diodes **DMG1012T-7** |
| LEDs | SunLED **XZCDGK53W-1VF** (0603, green InGaN, 130°) | 10 | Rated at 2 mA. See [LEDs](#leds) for alternates |
| Hysteresis network | 14 MΩ / 10 MΩ / 66 MΩ (2 × 33 MΩ) | 1 set | ~100 nA total, see [Comparator](#comparator-and-discharge-mosfet) |
| Dev interface (ornament) | Samtec **FTSH-106-02-L-DH** (2 × 6, 1.27 mm, right-angle male) | 1 | On the bottom edge. Left unpopulated on "gift" ornaments |
| Dev interface (dev board) | Samtec **FLE-106** series (2 × 6, 1.27 mm vertical socket) | 1 | Mates directly with the FTSH -02 post length; no cable |
| Dev MCU | ST **STM32G431KBT6** (LQFP32) | 1 (dev board) | USB device + USB DFU bootloader, 12-bit ADCs, DAC, on-chip op-amps |

### Structure and shape

* **Form factor:** round, ~70 mm diameter, 1.0–1.6 mm FR-4 with a hanging hole at the top. A star outline also works if the four 23 × 8 mm cells sit on the points.
* **Front face:** the four solar cells arranged as a square "frame" (each cell one side of a ~50 mm square), with the 10 LEDs on a ring around the outside edge.
* **Back face:** comparator, counter, MOSFETs, capacitor bank and the dev interface pads, plus silkscreen art.
* **Shading:** the four cells are **in series**, so the string current equals the current of the **least-lit cell**. An ornament on a tree rotates and gets shaded by branches. **Rev A is a one-face design:** all four cells are on the face that points into the room. A second string on the back is a possible future revision (see [Future ideas](#future-ideas)).
* **Finish:** black solder mask with white silkscreen looks good, but keep mask and silkscreen *off* the cell windows. Wash off flux thoroughly, because the comparator divider runs at tens of MΩ.

### Dev board vs real board

| | TWNKL-100µ (ornament) | TWNKL-DEV (dev board) |
|---|---|---|
| Power | Solar only | USB-C |
| Job | Be the product | Measure, characterise and tune the ornament |
| MCU | None | STM32G431KBT6 |
| Talks to the other board through | 2 × 6, 1.27 mm right-angle male header + solder jumpers | 2 × 6, 1.27 mm vertical socket (the ornament plugs straight in) |
| Stays on the tree? | Yes | No |

The rule that drives every interface decision: **the dev board must be able to observe the ornament without loading it.** At these currents (a few µA in, under 1 µA standby), one unpowered MCU pin or a careless 1 MΩ divider would swamp the circuit being measured.

### Altium project structure

```
Merry-Microfarad/
├── Libraries/            shared component library (one source of truth for both boards)
├── TWNKL-100u/           ornament PCB project (.PrjPcb)
│   ├── TWNKL-100u.SchDoc
│   ├── TWNKL-100u-Round.PcbDoc
│   └── TWNKL-100u-Star.PcbDoc   (added later; same schematic, different outline)
├── TWNKL-DEV/            dev board PCB project (.PrjPcb)
└── (optional) Merry-Microfarad.PrjMbd   multi-board project, only if wanted later
```

* **One ornament schematic, several board shapes.** As long as the circuit is the same, keep one ornament project and add a PcbDoc per outline. Use Altium **variants** for populate/DNP differences (MAX9117 vs TLV3691, header fitted or not). Split into separate projects only once the schematics actually differ.
* **The multi-board project is optional.** Its value here is checking that the 2 × 6 header pinout matches between TWNKL-DEV and each ornament. It just references the existing `.PrjPcb` files, so it can be added at any time without restructuring. Give the header components a `System = Connector` parameter in the library now so that option stays open.


---

## TWNKL-100µ Board

### Solar cells

#### Why KXOB25-05X3F and not BPW34

The project started with BPW34 photodiodes as the harvesters. The datasheet test points are lab conditions: **47 µA** short-circuit current and **350 mV** open-circuit voltage at $1\ \text{mW/cm}^2$ of 950 nm infrared light, and **70 µA** at 1 klx of *incandescent* (Illuminant A) light *(datasheet)*. Folding the BPW34 spectral sensitivity curve into real light spectra gives *(model)*:

| Light source | BPW34 $I_{sc}$ per lux |
|---|---|
| Incandescent (Illuminant A) | ~67 nA/lx (validates against the 70 µA/klx datasheet figure) |
| Daylight | ~18 nA/lx |
| **White LED room lighting** | **~7.5 nA/lx** |

Under LED lighting a BPW34 makes ~9× less current per lux than its 1 klx spec suggests. Its open-circuit voltage also collapses logarithmically to ~0.16–0.25 V indoors. At 200 lx that is only ~0.2 µW per diode.

The **KXOB25-05X3F** is three solar-grade monocrystalline cells in series in a 23 × 8 mm SMD package. Its 1-sun ratings are $V_{oc} = 2.07\ \text{V}$, $I_{sc} = 19.5\ \text{mA}$ and $P_{mpp} = 30.7\ \text{mW}$ at 1.67 V, with fill factor > 70 % *(datasheet)*. The manufacturer gives no indoor numbers, so the indoor values below are *(model)*:

| | BPW34 | KXOB25-05X3F |
|---|---|---|
| Footprint | 5.4 × 4.3 mm | 23 × 8 mm |
| $I_{sc}$ at 200 lx white LED | ~1.5 µA | ~11.7 µA |
| $V_{oc}$ at 200 lx | ~0.22 V | ~1.3 V |
| $P_{mpp}$ at 200 lx | ~0.2 µW | ~11 µW |
| Mounting | Through-hole (VBPW34S is the SMD version) | SMD, reflow or careful hand solder |

One KXOB25 ≈ 50 BPW34s ≈ 3× a 16-BPW34 array, in about half the board area.

#### Cell model used for all estimates

Photocurrent is linear in illuminance:

$$
I_{sc} \approx k_{lux}\,E_v, \qquad k_{lux} \approx 58\ \text{nA/lx per KXOB25 (white LED light, model)}
$$

Open-circuit voltage is logarithmic. Referenced to the 1-sun datasheet point, per cell:

$$
V_{oc,cell}(I_{sc}) \approx V_{oc,ref} - n\,V_T \ln\!\left(\frac{I_{sc,ref}}{I_{sc}}\right), \qquad V_{oc,ref} = 0.69\ \text{V},\ I_{sc,ref} = 19.5\ \text{mA},\ n \approx 1.3,\ V_T = 25.7\ \text{mV}
$$

Maximum power point:

$$
P_{mpp} \approx FF \cdot V_{oc} \cdot I_{sc}, \qquad FF \approx 0.7
$$

| Illuminance (white LED) | $I_{sc}$ per KXOB25 | $V_{oc}$ per KXOB25 | $P_{mpp}$ per KXOB25 |
|---|---|---|---|
| 50 lx (evening, tree branch) | 2.9 µA | 1.19 V | 2.4 µW |
| 200 lx (bright living room) | 11.7 µA | 1.33 V | 10.9 µW |
| 500 lx (office-bright / near a lamp) | 29.4 µA | 1.42 V | 29.2 µW |

> ⚠️ ANYSOLAR's application text says fluorescent office light gives roughly 200–500× less power than bright sun. That would put one KXOB25 at ~60–150 µW, about 2× above this model. Treat the model as conservative and **measure** (see [Test Plan](#test-plan)).

#### Topology: 4 in series, direct charge (no boost converter)

The cells charge the capacitor bank directly. There is no BQ25504-style boost converter: it would need ≥ 600 mV and ~15 µW just to cold start, it burns ~330 nA quiescent, and it runs at only ~60 % efficiency at µA inputs.

With 4 panels (12 cells) in series:

$$
V_{oc,string} = 4 \times V_{oc,panel} \approx 4.8\text{–}5.7\ \text{V} \quad (50\text{–}500\ \text{lx})
$$

The bank only swings between 2.7 V and 3.3 V, which is ≤ ~70 % of $V_{oc,string}$. On the flat part of the I–V curve the string behaves as a near-ideal **current source**. The charging current is one panel's $I_{sc}$ and the harvested power is:

$$
P_{in} \approx I_{sc}\,\bar{V}_{cap}, \qquad \bar{V}_{cap} = \frac{V_{hi} + V_{lo}}{2} = 3.0\ \text{V}
$$

| Illuminance | $I_{sc}$ (charging current) | $P_{in}$ |
|---|---|---|
| 50 lx | 2.9 µA | 8.7 µW |
| 200 lx | 11.7 µA | 35 µW |
| 500 lx | 29.4 µA | 88 µW |

At night the bank slowly leaks back through the cells: 12 cells share 3.3 V, about 0.28 V each, which gives roughly tens of nA *(model)*. That's harmless, because nothing needs to survive the night. No blocking diode is needed for the single-string version.

Solder jumpers on the ornament allow **4s** (default), **3s** and **2s2p** so the dev board can compare arrangements (see [Dev board interface](#dev-board-interface)).

#### Soldering the cells

* The datasheet allows hand soldering **below 260 °C for 2 s**. It recommends a low-temperature alloy such as **Sn42/Bi58** for reflow (≈220 °C peak profile).
* The contacts are pads on the **underside**, at the short ends. The PCB pads are **extended 1–1.5 mm beyond the package** so the iron heats exposed copper and solder wicks underneath (TI's SolarBIT layout note recommends at least 0.5 mm). Vias in the pads are an alternative for feeding solder from the back.
* The part is MSL 3: once the bag is opened, bake at 140 °C for 1 h before any hotplate or oven reflow. A hotplate with Sn42Bi58 paste at ~160–180 °C is the preferred assembly method.
* No chlorinated solvents. IPA is fine.

### LEDs

#### Type

**Green InGaN** (≈520–530 nm). Low-power InGaN greens peak in efficiency around **1–4 mA**, and many are bright enough as indicators below **0.5 mA**. Green also sits near the peak of the eye's photopic sensitivity. Red AlInGaP parts have a lower forward voltage (good: a bigger usable capacitor window) but need far more current to look equally bright at these levels.

Planning forward voltage: $V_f \approx 2.65\ \text{V}$ typ at 2 mA (up to 3.0 V max for some parts), and higher during the ~6 mA flash peak.

#### Selected parts

All of these are 0603 InGaN greens whose brightness is **specified at 2 mA**, i.e. built for exactly this current range.

| Part | Lens / angle | $I_v$ at 2 mA | Role |
|---|---|---|---|
| **SunLED XZCDGK53W-1VF** | Flat, 130° | 50 min / 98 typ mcd | **Baseline.** The wide angle suits an ornament seen from every side |
| SunLED XZCDGK53W-8VF | Dome, 60° | 250 min / 417 typ mcd | Much brighter head-on, narrower. Good where the ornament faces the viewer |
| Kingbright KPT-1608LVZGCK | Flat, 130° | 50 min / 100 typ mcd | Second source for the baseline. $V_f$ 2.65 V typ, 3.0 V max |
| Kingbright KPTD-1608LVZGCK | Dome, 60° | ~220 mcd | Second source for the dome option |

> A narrow dome concentrates the same light into a smaller cone, so its mcd figure looks larger. Compare parts **by eye on the dev board** at the actual flash charge.

> ⚠️ **Forward voltage vs. the window:** with $V_{lo} = 2.7\ \text{V}$, an LED near its 3.0 V max $V_f$ wastes part of each flash. The string's open-circuit voltage (~4.8–5.7 V) leaves room to raise the window (e.g. 2.9–3.5 V) if bench tests call for it. Every part on the bank is rated for that. Leave the hysteresis resistors easy to swap.

#### How bright is a flash?

Flashes shorter than the eye's critical duration ($t_c \approx 100\ \text{ms}$) are judged by their **total light**, not their peak (Bloch's law):

$$
L \cdot t = \text{const} \qquad (t < t_c)
$$

An LED's light output tracks its current, so **perceived flash brightness ∝ charge through the LED**. When the bank dumps from $V_{hi}$ to $V_{lo}$ through a series LED, all of that charge goes through the LED:

$$
Q_{flash} = C\,(V_{hi} - V_{lo}) = C\,\Delta V
$$

Working targets *(estimates, to be calibrated by eye on the dev board)*:

| $Q_{flash}$ | Appearance |
|---|---|
| < 15 µC | Faint glint |
| ~30–60 µC | Indicator-LED bright (e.g. 2 mA × 20 ms = 40 µC) |
| ~130 µC | Bold flash |
| > 250 µC | Very bright pop |

### Capacitor bank

#### Energy, charge and efficiency

$$
E_{cycle} = \tfrac{1}{2}C\left(V_{hi}^2 - V_{lo}^2\right) = C\,\Delta V\,\bar{V}
$$

The LED receives $Q_{flash} V_f$. The rest is dropped in the series resistor and MOSFETs:

$$
\eta_{LED} = \frac{V_f}{\bar{V}} = \frac{2.55\ \text{V}}{3.0\ \text{V}} \approx 85\,\%
$$

The lower threshold must stay above $V_f$ plus a little headroom, otherwise the tail of the discharge is wasted making no light. That's why the window is 2.7–3.3 V for green. A red LED ($V_f \approx 1.8\ \text{V}$) could use 2.0–3.0 V.

#### Standby (quiescent) current budget

Everything permanently connected to the bank, at $V_{cap} \approx 3\ \text{V}$:

| Load | Current | Notes |
|---|---|---|
| MAX9117 comparator + reference | 600 nA | *(datasheet)* typical |
| Hysteresis divider + feedback | ~125 nA | ≈ 3 V / 24 MΩ |
| 74HC4017 counter (static) | ~50 nA | *(estimate)*: CMOS static current is tiny typical, µA-level max. **Measure.** |
| 11 × MOSFET $I_{DSS}$ | ~11 nA | ~1 nA each at low $V_{DS}$ *(estimate)* |
| MLCC leakage (100 µF) | ~5 nA | *(estimate)* |
| **Total $I_q$** | **≈ 0.79 µA** | ≈ 2.4 µW |

$$
I_q = \sum_k I_k \approx 0.79\ \mu\text{A} \quad\Rightarrow\quad P_q = I_q\,\bar V \approx 2.4\ \mu\text{W}
$$

At 50 lx that is ~27 % of the harvest. Swapping the MAX9117 for a **TLV3691** (75 nA typ) plus a sub-µA reference could bring $I_q$ to ~0.27 µA. That's the main optimisation to evaluate on TWNKL-DEV.

#### Flash interval vs capacitor size

Because the string is a current source, the cleanest way to write the budget is in current:

$$
T_{flash} = \frac{C\,\Delta V}{I_{sc} - I_q}, \qquad \Delta V = 0.6\ \text{V},\ I_q = 0.79\ \mu\text{A}
$$

| $C_{eff}$ | $Q_{flash}$ | $E_{cycle}$ | 50 lx ($I_{sc}$ 2.9 µA) | 200 lx (11.7 µA) | 500 lx (29.4 µA) |
|---|---|---|---|---|---|
| 22 µF | 13 µC | 40 µJ | 6.3 s | 1.2 s | 0.5 s |
| 47 µF | 28 µC | 85 µJ | 13 s | 2.6 s | 1.0 s |
| **100 µF** | **60 µC** | **180 µJ** | **28 s** | **5.5 s** | **2.1 s** |
| 220 µF | 132 µC | 396 µJ | 63 s | 12 s | 4.6 s |
| 470 µF | 282 µC | 846 µJ | 134 s | 26 s | 9.9 s |

The average light output is fixed by the harvest. The capacitor only decides whether it comes out as **many small twinkles or few big pops**. 47–100 µF is the starting point: clearly visible flashes every few seconds under a lit tree.

#### Picking the capacitors

* **MLCC only.** A 100 µF tantalum or electrolytic can leak several µA, which is more than the whole evening harvest.
* **DC-bias derating:** a "100 µF 6.3 V X5R" may only give 40–60 µF at 3 V. Use the manufacturer's bias curve, size for **$C_{eff}$**, and parallel parts. Higher-voltage-rated and physically larger cases derate less.
* Leave footprints for up to 4 × 1206/1210 MLCCs so the bank can be tuned without a respin.

### Comparator and discharge MOSFET

#### Comparator with hysteresis

The MAX9117 runs directly from the bank (it is guaranteed down to 1.6 V) and has its 1.252 V reference tied internally to the inverting input. The bank voltage is divided onto IN+, and positive feedback from OUT sets the window:

* $R_1$: $V_{cap}$ → IN+
* $R_2$: IN+ → GND
* $R_f$: OUT → IN+

The output swings rail to rail, and the rail *is* $V_{cap}$, so both thresholds are pure resistor ratios:

$$
V_{hi} = V_{ref}\,\frac{R_1 + (R_2 \parallel R_f)}{R_2 \parallel R_f} \qquad \text{(rising; OUT low)}
$$

$$
V_{lo} = V_{ref}\,\frac{R_2 + (R_1 \parallel R_f)}{R_2} \qquad \text{(falling; OUT high)}
$$

Worked values for a 2.7–3.3 V window:

| | Value |
|---|---|
| $R_2$ | 10 MΩ |
| $R_1$ | 14.0 MΩ |
| $R_f$ | 66 MΩ (2 × 33 MΩ in series) |
| $V_{hi}$ | 3.27 V |
| $V_{lo}$ | 2.70 V |
| Divider current | ~110–140 nA |

Layout rules for the high-impedance node: a guard ring around IN+, short traces, no silkscreen under the resistors, and **wash the board**. Flux residue at tens of MΩ shifts the thresholds.

#### Discharge path and flash length

Each LED's anode connects to $V_{cap}$ through a shared series resistor $R_{LED}$. Its cathode goes through its own **select MOSFET** (gated by a counter output) and then through one shared **dump MOSFET** (gated by the comparator) to GND. A flash only happens through the one LED whose select FET is on, during the time the dump FET is on.

The flash is approximately an RC decay towards $V_f$:

$$
t_{flash} \approx R_{LED}\,C\,\ln\!\left(\frac{V_{hi} - V_f}{V_{lo} - V_f}\right), \qquad I_{pk} = \frac{V_{hi} - V_f}{R_{LED}}
$$

For $t_{flash} \approx 20\ \text{ms}$ (comfortably inside Bloch's window), with $V_f = 2.55\ \text{V}$:

| $C_{eff}$ | $R_{LED}$ | $I_{pk}$ |
|---|---|---|
| 47 µF | 264 Ω | 2.8 mA |
| 100 µF | 124 Ω | 6.0 mA |
| 220 µF | 56 Ω | 13 mA |

* **MOSFETs: Toshiba SSM3K56FS,LF.** The gate drive is only 2.7–3.3 V. This part has $V_{GS(th)}$ 0.4–1.0 V and $R_{DS(on)}$ specified at 1.5, 1.8, 2.5 and 4.5 V. Its 840 mΩ max at 1.5 V is negligible next to the ~124 Ω LED resistor. It comes in SOT-416 / SC-75, 3 pins, which can be hand soldered. Alternate: **Diodes DMG1012T-7** (SOT-523, $V_{GS(th)}$ 0.5–1.0 V, $I_{DSS}$ ≤ 100 nA at 20 V), but check its lead time. Datasheet $I_{DSS}$ is a worst case at 20 V, and 11 parts leak in parallel, so **measure** the real leakage at ~3 V on the dev board (Test 4).
* **Optional constant current:** replacing $R_{LED}$ with a simple current sink makes every flash the same brightness regardless of the RC tail. Evaluate on the dev board first.

### Counter twinkle "animation"

The 74HC4017 decade counter is powered from the bank. Its 10 one-hot outputs drive the 10 LED select MOSFETs.

* **Advance after the flash, not during it.** Tie the counter's CLOCK input high and drive CLOCK INHIBIT (CE) from the comparator output. The 4017 advances on the falling edge of CLOCK INHIBIT while CLOCK is high, which happens at the *end* of a flash, so the selected LED never changes mid-flash. *(Confirm the edge behaviour against the exact vendor datasheet during bring-up.)*
* **Pattern:** the count order is fixed (Q0 → Q9). Make the result look random by placing LEDs around the ring in a scrambled order, e.g. positions `0, 6, 3, 9, 1, 7, 4, 8, 2, 5`.
* **Shorter loops:** tie $Q_n$ to RESET for an n-LED cycle, or use some outputs to light pairs/groups.
* **Brown-out:** at night the bank discharges and the counter forgets its state. That's harmless, because it just starts somewhere new in the morning.
* **Upgrade path (Rev B+):** a shift register + XOR gate (LFSR) gives a pseudo-random sequence for a few hundred nA more. Measure first.

**Why 74HC4017 over CD4017B:** the 74HC family is specified down to 2 V, while classic CD4017B parts are characterised from about 3 V (one vendor function-tests at 2.8 V). Our window dips to 2.7 V.

### Dev board interface

The ornament has to be fully functional with nothing attached, but measurable when TWNKL-DEV is attached.

#### Solder jumpers on the ornament

| Jumper | Default | Purpose |
|---|---|---|
| SJ_STR | Closed | Cell string → bank. Open it to I–V trace the string alone. |
| SJ_LOGIC | Closed | Bank → comparator/counter supply. Open it to measure cap leakage alone. |
| SJ_TOPO (×n) | 4s | Reconfigure the cells: 4s / 3s / 2s2p |

#### Interface header (2 × 6, 1.27 mm)

A **right-angle 2 × 6, 1.27 mm male header** (Samtec FTSH-106-02-L-DH) on the ornament's bottom edge, opposite the hanging hole. It plugs **directly** into a vertical **2 × 6, 1.27 mm socket** (Samtec FLE-106 series) on TWNKL-DEV. There's no cable, no pogo pins and no alignment bracket. Plugged in, the ornament stands upright like a card, with its cells facing the room and nothing on the dev board shading them.

| Pin | Signal | Notes |
|---|---|---|
| 1 | GND | Ornament ground = the dev board's analog ground |
| 2 | VCAP_SNS | Bank voltage, to the dev board's fA–pA buffer through 10 MΩ |
| 3 | GND | Guard between the high-impedance sense lines |
| 4 | VSTR_SNS | Cell string + (after SJ_STR opened) for I–V tracing |
| 5 | GND | Guard |
| 6 | VSTR_SINK | String + to the dev board's programmable current sink |
| 7 | VCAP_INJ | Fake-solar-cell current injection into the bank |
| 8 | GND | Guard between the analog and digital groups |
| 9 | FLASH | Comparator output, through 100 kΩ, for counting flashes |
| 10 | CNT_Q0 | Counter position sync (through 100 kΩ) |
| 11 | ID | Resistor to GND so the dev board detects which ornament revision is attached |
| 12 | GND | |

* **Why 2 × 6 and not 2 × 5:** a 2 × 5, 1.27 mm footprint is the standard Cortex debug (SWD) connector. Giving the ornament a different pin count means it can never be mistaken for a debug port. The extra pins become ground guards.
* **Reverse-insertion safe:** a 2-row header can be plugged in rotated 180°, which maps pin $n \to 13-n$. The pinout is arranged so that every swapped pair is harmless:

| Pair | Signals | What happens if reversed |
|---|---|---|
| 1 ↔ 12 | GND ↔ GND | Nothing |
| 2 ↔ 11 | VCAP_SNS ↔ ID | Buffer reads the ID resistor; the ID pull-up trickles current into the bank (≤ 3.3 V, harmless) |
| 3 ↔ 10 | GND ↔ CNT_Q0 | Counter output loaded through its 100 kΩ |
| 4 ↔ 9 | VSTR_SNS ↔ FLASH | Buffer reads FLASH, capture input reads the string. Both high-Z |
| 5 ↔ 8 | GND ↔ GND | Nothing |
| 6 ↔ 7 | VSTR_SINK ↔ VCAP_INJ | Sink pulls on the bank, source pushes ≤ 50 µA into the string. Both current-limited |

  The firmware checks the ID reading at connect and reports `REVERSED?` if it looks wrong. Pin 1 is also marked on both silkscreens.
* **Mating:** in the FTSH series the post length sets the mate (the -02 post is specified to mate with FLE sockets). Confirm the exact FLE suffix with Samtec's mating-height tool before ordering. A generic 1.27 mm male/female pair also works if the post length matches the socket.
* **Gift ornaments:** leave the header unpopulated. The footprint stays for later measurement.

---

## Custom Dev Board (TWNKL-DEV)

A single USB-powered board that measures the ornament without disturbing it. It can stand in for real room light with a programmable current source, and it lets the LED drive be tuned by eye. Using a custom MCU board instead of an off-the-shelf one plus an adapter keeps the low-current front end, the interface and the MCU on one ground and one layout.

### Which microcontroller

**ST STM32G431KBT6** (LQFP32, 7 × 7 mm, 0.8 mm pitch, so it can be hand soldered).

* Cortex-M4F at 170 MHz, 128 KB flash.
* **USB device** (CDC serial for logging/commands).
* **2 × 12-bit ADCs**, a **DAC**, **on-chip op-amps** and **comparators**. Enough analog to run the current sink, the fake-solar source and the LED pulse driver without extra DAC chips.
* The **NUCLEO-G431KB** board uses the same chip, so firmware can start before the custom PCB arrives.
* Confirm DAC/op-amp pin mapping for the 32-pin package in STM32CubeMX before layout.

#### Programming over USB

The STM32G431 has ST's factory **USB DFU bootloader** in system memory, so the board can be flashed over its own USB-C port with STM32CubeProgrammer. No ST-LINK is needed for routine updates.

* **First program over USB, no ST-LINK needed.** A blank chip with factory option bytes enters the bootloader when BOOT0 is high at reset. So the very first firmware can go in over USB.
* **Hardware entry:** a **BOOT0 button** (pull BOOT0/PB8 high) plus a **RESET button**. Hold BOOT0, tap RESET, and the board enumerates as a DFU device. Leave PB8 otherwise unused, because it's shared with BOOT0. **Don't** disable the BOOT0 pin in the option bytes: it's the recovery path if firmware ever breaks USB.
* **Software entry:** a `bootloader` command in the USB CDC shell that jumps to the system-memory bootloader, so day-to-day updates need no buttons.
* **Keep the bootloader's other interfaces quiet.** The bootloader scans its other interfaces (USART, I²C, SPI, FDCAN) as well as USB, and activity or pull-ups on those pins can make it lock onto the wrong one. Check AN2606's STM32G431 table and keep those pins free of pull-ups during reset.
* **USB clock:** ST staff state that the G4's DFU bootloader runs USB from the internal HSI48 oscillator, so **no crystal is required**. Keep an unpopulated crystal footprint as cheap insurance.
* **SWD as pads, not a header:** five unpopulated pads (3V3, GND, SWDIO, SWCLK, NRST) or an unpopulated 2 × 5 footprint. You don't need them to program the board. Solder wires on only if you want breakpoint debugging or need to recover a badly bricked chip.

Firmware outline: USB CDC command shell (`set sink 5uA`, `sweep iv`, `log vcap 1s`, `pulse 3mA 20ms`), streaming CSV to a Python script on the PC for plotting.

### Low-current measurement (and whether an external ADC is needed)

The ADC's own supply current doesn't matter, because TWNKL-DEV is on USB power. What matters is **input loading**: every ADC sample pulls charge from the node being measured, so the ornament nodes are always **buffered** first.

```
VCAP_SNS ──10 MΩ──┬── fA/pA-input CMOS op-amp (follower, 5 V rail) ── divider ── STM32 ADC
                  └── guard ring driven by follower output
```

* **Buffer op-amp:** an electrometer-grade CMOS op-amp with fA–pA input bias (LMP7721-class, or MCP6041-class at 1 pA). Power it from the 5 V rail so it can follow strings up to ~5.5 V. Check the exact input range against the chosen part.
* **Series 10 MΩ:** this limits back-feed into the ornament if the dev board is unpowered but plugged in, to $(3.3 - 0.6)\ \text{V} / 10\ \text{M}\Omega \approx 0.27\ \mu\text{A}$ worst case. The error at 1 pA bias is only 10 µV.
* **The capacitor is the ammeter.** Log $V_{cap}(t)$ and differentiate:

$$
I = C\,\frac{dV}{dt}
$$

Example: 10 nA of leakage on 100 µF gives $dV/dt = 100\ \mu\text{V/s}$. With the STM32's 12-bit ADC oversampled to ~14 bits across a 0–5.5 V scaled range, the LSB is ≈ 0.34 mV. A least-squares slope over 60 s resolves sub-nA currents. **The internal ADC is enough.** Leave an **optional footprint for a 16-bit I²C ΔΣ ADC (ADS1115-class)** in case noise is worse than expected.

* Measure the bank's actual capacitance once with a known injected current (see the fake solar cell below), so $C$ in the equation is a measured value, not a nominal one.

### Current-voltage curve tracer

A DAC-programmed **low-side current sink** across the cell string (with SJ_STR open):

```
VSTR_SINK ── N-MOSFET drain │ source ── R_s (range) ── GND
                op-amp: +in = DAC, −in = top of R_s, out = gate
```

$$
I_{sink} = \frac{V_{DAC}}{R_s}, \qquad \text{LSB} = \frac{3.3\ \text{V}}{4096\,R_s}
$$

| Range | $R_s$ | Full scale | Step |
|---|---|---|---|
| Low | 1 MΩ | 3.3 µA | 0.8 nA |
| Mid | 100 kΩ | 33 µA | 8 nA |
| High | 10 kΩ | 330 µA | 80 nA |

Ranges switch with small MOSFETs on the low side of $R_s$, where switch leakage matters least. Firmware sweeps the sink from 0 to $I_{sc}$ while logging the buffered string voltage. That gives the full I–V curve, $V_{oc}$, $I_{sc}$, fill factor and the maximum-power point. Do this for every topology (4s / 3s / 2s2p) and every lighting condition.

### Cap charge twinkle testing

* **Fake solar cell:** an op-amp-controlled P-MOSFET high-side current source from the 5 V rail into VCAP_INJ, programmable 0–50 µA. It replays "50 lx" or "200 lx" repeatably at the desk:

$$
I_{inj} = \frac{V_{5V} - V_{set}}{R_{src}}
$$

* **Flash logging:** the MCU timestamps every FLASH edge (timer input capture). That gives the flash interval and flash duration, and combined with the $V_{cap}$ trace, the actual $\Delta V$ per flash.
* **On-board capacitor fixture:** a replica of the ornament's comparator/counter/dump circuit, with a socket/jumper field of MLCC footprints (22 / 47 / 100 / 220 µF) for fast A/B tests without touching the ornament.

### Dev LEDs for current pulse amplitude and width testing

* A second DAC channel drives a **constant-current sink** (op-amp + N-MOSFET + 100 Ω sense): 0–30 mA, with the pulse width set by a timer in one-pulse mode (1–200 ms).
* **Sockets / footprints for 4–6 candidate LEDs** (the [selected parts](#selected-parts), flat vs. dome, plus any newcomers) so they can be compared side by side.
* **Perception test mode:** the firmware plays pulses of equal charge ($I \times t$ held constant) at different widths. Use it to confirm Bloch's law in a real living room at night and to settle on the target $Q_{flash}$, which sets $C$.
* **Judged by eye, on purpose.** There is no photometer on the board. Human eyes are the only thing that will ever judge the ornament, so they are the measuring instrument for LED choice, pulse shape and flash charge.

### Dev LEDs for USB power, debug and display

* VBUS / 3.3 V power LEDs, plus 2 user LEDs (heartbeat, "logging").
* Serial (USB CDC) is the primary debug path.
* *Optional, if feeling crazy:* a 4-digit 7-segment display on an I²C LED driver, showing live $V_{cap}$, µA or lux. Leave the footprint unpopulated by default.
* **All dev-board LEDs run from the USB rail** and never share a return path with the ornament's analog ground.

### Light level (no dedicated light sensor)

There is no lux sensor on the board, which saves cost and an I²C part. **The cells themselves are the light sensor.** Photocurrent is linear in illuminance, so the bank's charging slope between flashes is a relative light meter:

$$
I_{sc} = C\,\frac{dV_{cap}}{dt}\bigg|_{\text{charging}} + I_q \qquad\Rightarrow\qquad \frac{E_{v,1}}{E_{v,2}} \approx \frac{I_{sc,1}}{I_{sc,2}}
$$

* $I_q$ is measured once with SJ_STR open in the dark (Test 4). $C$ is measured once with the fake-solar source (known current in, slope out).
* This holds while the bank stays well below the string's $V_{oc}$ (the current-source region), which the 2.7–3.3 V window ensures.
* For an absolute number, open SJ_STR and read $I_{sc}$ directly with the I–V tracer at 0 V.
* Even with nothing attached, the **flash rate is a light meter**: $T_{flash} = C\,\Delta V / (I_{sc} - I_q)$.
* If absolute lux is ever wanted (e.g. to compare against the model's $k_{lux}$), a one-off reading from a phone lux app or a handheld meter at the same spot is enough to calibrate the ratio.

### TWNKL-100µ board interface

* **Vertical 2 × 6, 1.27 mm socket** on TWNKL-DEV. The ornament's right-angle header plugs straight in (see [Interface header](#interface-header-2--6-127-mm)). Put the socket near a board edge so the standing ornament overhangs nothing.
* **Grounding:** a single star point. Ornament GND joins the dev board at the analog ground only.
* **Power-up order:** the firmware keeps the buffer powered whenever the board has USB. Unplug the ornament from the dev board before "true standalone" tests.
* **Guarding:** the VCAP_SNS and VSTR_SNS traces have driven guard traces from the buffer outputs all the way to the header. The header's interleaved GND pins carry that separation through the connector.
* **ID resistor read** at connect, so logs record which ornament revision was measured.

#### Dev board block summary

```mermaid
flowchart TB
    USB[USB-C 5 V] --> LDO[3.3 V LDO]
    LDO --> MCU[STM32G431KBT6]
    USB --> AFE[5 V analog rail]
    subgraph DEV [TWNKL-DEV]
        MCU -->|DAC1| SINK[I–V current sink<br/>1M/100k/10k ranges]
        MCU -->|DAC2 / PWM| SRC[Fake solar source<br/>0–50 µA]
        MCU -->|DAC2 + TIM| LEDDRV[LED pulse driver<br/>0–30 mA, 1–200 ms]
        BUF[fA/pA buffers] -->|ADC| MCU
        MCU -->|TIM capture| FL[FLASH / CNT_Q0 inputs]
        SWD[SWD pads, unpopulated] --- MCU
        BTN[BOOT0 + RESET buttons] --- MCU
    end
    SINK --- HDR[2×6 1.27 mm socket]
    SRC --- HDR
    BUF --- HDR
    FL --- HDR
    HDR ---|direct plug-in| ORN[TWNKL-100µ]
```

---

## Future ideas

* **Two-faced ornament:** ornaments spin, so a second 4-cell string on the back face, OR-ed into the bank through low-leakage diodes, would charge from whichever face sees more light. Deferred: Rev A is one-faced.
* **LFSR "random" twinkle** in place of the fixed 4017 sequence.
* **TLV3691 + nanopower reference** in place of the MAX9117, to cut standby current by about 0.5 µA.

---

## Test Plan

| # | Test | Setup | Output |
|---|---|---|---|
| 1 | Single-cell characterisation | One KXOB25, SJ_STR open, I–V sweep at the real tree location (evening + daytime) | $I_{sc}$, $V_{oc}$, relative light map of the room |
| 2 | String topology | 4s / 3s / 2s2p sweeps | Best topology for a 2.7–3.3 V window |
| 3 | Shading / rotation | Rotate ornament 0–360°, partly shade one cell | Placement sensitivity of the one-face design |
| 4 | Standby current | SJ_STR open, dark box, log $V_{cap}$ overnight | Measured $I_q$ (cap leakage + logic) |
| 5 | Comparator swap | MAX9117 vs TLV3691 + reference | $I_q$ saving vs threshold stability |
| 6 | LED selection | Equal-charge pulses on each candidate LED, judged by eye in a dim room | Best LED, minimum visible $Q_{flash}$ |
| 7 | Capacitor sizing | Fake-solar replay of 50 / 200 / 500 lx with 47 / 100 / 220 µF | Final $C_{eff}$ and $R_{LED}$ |
| 8 | Standalone soak | Dev board removed, ornament on the tree for 3 evenings | Real twinkle rate (count flashes with a camera) |

---

## References

* Vishay BPW34 / BPW34S datasheet: https://www.farnell.com/datasheets/463636.pdf
* ANYSOLAR KXOB25-05X3TF / -05X3F datasheet: https://cdn.eicom.ru/media/PDF/1625060.pdf
* TI TIDU383 (SolarBIT layout & soldering notes): https://ti.com/lit/pdf/tidu383
* TI BQ25504 datasheet (why it was dropped): https://www.ti.com/product/BQ25504
* Maxim / Analog Devices MAX9117–MAX9120 datasheet: https://www.analog.com/en/products/max9119
* TI TLV3691 datasheet: https://ti.com/lit/gpn/tlv3691
* CD4017B datasheets (Renesas): https://www.renesas.com/en/document/dst/cd4017bms-cd4022bms-datasheet
* ST STM32G431KB: https://www.st.com/en/microcontrollers-microprocessors/stm32g431kb.html
* ST NUCLEO-G431KB user manual (UM2397)
* ST AN2606, STM32 system memory boot mode (USB DFU bootloader): https://www.st.com/resource/en/application_note/an2606-stm32-microcontroller-system-memory-boot-mode-stmicroelectronics.pdf
* Altium multi-board design: https://www.altium.com/documentation/altium-designer/multi-board-design-overview
* D. Klipstein, "LEDs good at low current": https://donklipstein.com/ledlocul.html
* FAA AM70-15 (Bloch's law and flash brightness): https://www.faa.gov/sites/faa.gov/files/data_research/research/med_humanfacs/oamtechreports/AM70-15.pdf
