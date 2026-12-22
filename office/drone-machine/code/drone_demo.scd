// =====================================================================
// DRONE SYNTH DEMO — SuperCollider
// A desktop stand-in for the eventual Pi + knobs build.
//
// HOW TO USE (Windows SuperCollider / scide):
// 1. Open this file in the SuperCollider IDE (scide).
// 2. Put your cursor in the "Boot server" block below and press
//    Ctrl+Enter (or Cmd+Enter on Mac) to run just that line.
// 3. Then run the SynthDef block, then the ~drone = Synth(...) block.
// 4. While it's playing, run individual lines under "LIVE CONTROL"
//    to change the sound in real time — this is what your physical
//    knobs will eventually do (~drone.set(\param, value)).
// 5. To stop, run the ~drone.free line at the very bottom.
//
// DESIGN NOTES (mirrors your build goals):
// - Multiple detuned oscillator layers = rich, evolving texture.
// - Slow independent LFOs on pitch/filter/pan = constant subtle drift,
//   so nothing loops in an obviously repeating way.
// - Named "knob" args (\brightness, \density, \drift, \space, etc.)
//   map 1:1 to what you'd wire to potentiometers via the ADS1115s —
//   each becomes a .kr control you'll drive from GPIO/ADC readings
//   instead of a slider, using the exact same synth.set() calls.
// =====================================================================

// --- Boot server -----------------------------------------------------
s.boot;

// --- SynthDef ----------------------------------------------------------
(
SynthDef(\droneMachine, {
	arg
	amp = 0.3,          // master volume knob
	freq = 55,          // fundamental (low drone root, e.g. A1)
	brightness = 0.3,   // filter cutoff knob (0-1)
	density = 4,        // number of detuned voices per layer (knob, integer feel)
	drift = 0.15,       // how much slow pitch wander (knob, 0-1)
	space = 0.4,        // reverb/room size knob (0-1)
	pan = 0;            // stereo center (could be fixed or a knob)

	var numVoices = 6;  // fixed layer count; density knob scales detune spread instead
	var voices, sig, filtFreq, lfoRate, mixed, wet;

	// Each voice: a saw/sine blend, slowly detuned and wandering in pitch.
	voices = Array.fill(numVoices, { |i|
		var detune, lfo, oscFreq, tone;

		// Slow, unique LFO per voice so layers never sync up = no audible loop.
		lfo = LFNoise2.kr(Rand(0.02, 0.08)).range(-1, 1);

		// Base detuning spread across voices, widened/narrowed by "density" knob.
		detune = (i - (numVoices/2)) * (0.5 + (density * 0.3));

		oscFreq = freq * (2 ** ((detune + (lfo * drift * 4)) / 12));

		// Blend a sine (pure, sub-like) with a soft saw (harmonic richness).
		tone = SinOsc.ar(oscFreq) * 0.6
			+ (Saw.ar(oscFreq) * 0.4 * LFNoise1.kr(Rand(0.05, 0.15)).range(0.3, 0.7));

		tone
	});

	sig = Mix(voices) / numVoices;

	// Slow-moving filter cutoff — "brightness" knob sets the ceiling,
	// an LFO wanders underneath it so the tone breathes over time.
	filtFreq = (brightness * 4000 + 200)
		* LFNoise2.kr(0.03).range(0.7, 1.0);
	sig = LPF.ar(sig, filtFreq.clip(80, 8000));

	// Gentle stereo width via slow independent panning per ear.
	sig = Pan2.ar(sig, pan + LFNoise2.kr(0.05).range(-0.3, 0.3));

	// Reverb / space knob — bigger room = more wash, less definition.
	wet = FreeVerb.ar(sig, mix: space, room: space.linlin(0, 1, 0.3, 0.95));
	mixed = (sig * (1 - space * 0.5)) + wet;

	Out.ar(0, mixed * amp);
}).add;
)

// --- Start the drone ---------------------------------------------------
(
~drone = Synth(\droneMachine, [
	\amp, 0.3,
	\freq, 55,
	\brightness, 0.3,
	\density, 4,
	\drift, 0.15,
	\space, 0.4,
]);
)

// --- LIVE CONTROL ------------------------------------------------------
// Run these one at a time while it's playing — this is exactly the
// message pattern your GPIO/ADS1115 code will send when a knob turns.

~drone.set(\brightness, 0.7);   // brighter / more open filter
~drone.set(\brightness, 0.15);  // darker / more muffled

~drone.set(\drift, 0.4);        // more pitch wander, unstable/eerie
~drone.set(\drift, 0.05);       // very still, almost static

~drone.set(\density, 7);        // wider detune spread, thicker cluster
~drone.set(\density, 1);        // narrower, more unison-like

~drone.set(\space, 0.8);        // huge cavernous reverb
~drone.set(\space, 0.1);        // dry, close

~drone.set(\freq, 41.2);        // change root note (E1)
~drone.set(\freq, 55);          // back to A1

~drone.set(\amp, 0.15);         // quieter (sleep-mode level)
~drone.set(\amp, 0.35);         // louder (background-work level)

// --- Stop ----------------------------------------------------------
~drone.free;
