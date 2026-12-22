// =====================================================================
// DRONE SYNTH DEMO v2 — Just Intonation, fading resonant harmonies
// =====================================================================

s.boot;

(
SynthDef(\droneJI, {
	arg
	amp = 0.3,
	freq = 55,          // root (drone fundamental), e.g. 55 = A1
	fadeRate = 0.3,      // KNOB: how fast voices swell in/out (higher = faster)
	spread = 1.0,        // KNOB: how many just-intonation partials are "in play" (0-1)
	brightness = 0.35,   // KNOB: filter cutoff
	space = 0.45,        // KNOB: reverb size
	drift = 0.02,        // KNOB: tiny pitch wobble for warmth (keep LOW for pure JI)
	pan = 0;

	var ratios, voices, sig, filtFreq, wet, mixed;

	// --- Just intonation ratios relative to the root ---
	// A spread of consonant intervals across ~2 octaves:
	// unison, maj3rd, 4th, 5th, maj6th, octave, 9th, 5th-up-an-octave, etc.
	ratios = [
		1/1, 5/4, 4/3, 3/2, 5/3, 2/1,
		9/4, 5/2, 8/3, 3/1
	];

	voices = Array.fill(ratios.size, { |i|
		var ratio, oscFreq, env, driftLfo, tone, fadeSpeed;

		ratio = ratios[i];
		oscFreq = freq * ratio;

		// Slight independent pitch wobble — keep small so JI intervals stay pure.
		driftLfo = LFNoise2.kr(Rand(0.03, 0.09)).range(-1, 1) * drift;
		oscFreq = oscFreq * (2 ** (driftLfo / 12));

		// Each voice has its OWN fade rate, so they swell in/out out of sync
		// with each other — this is what creates shifting harmonies over time.
		fadeSpeed = fadeRate * Rand(0.4, 1.6);
		env = LFNoise1.kr(fadeSpeed).range(0, 1).max(0).pow(3); // cubed = longer "off" valleys, cleaner swells

		// Higher/further partials naturally quieter, like real harmonic series.
		tone = SinOsc.ar(oscFreq) * env * (1 / (i + 1)).sqrt;

		// Only "activate" this partial if spread knob has opened it up.
		tone = tone * (spread > (i / ratios.size));

		tone
	});

	sig = Mix(voices) * 0.5;

	filtFreq = (brightness * 5000 + 300) * LFNoise2.kr(0.03).range(0.8, 1.0);
	sig = LPF.ar(sig, filtFreq.clip(100, 10000));

	sig = Pan2.ar(sig, pan + LFNoise2.kr(0.04).range(-0.25, 0.25));

	wet = FreeVerb.ar(sig, mix: space, room: space.linlin(0, 1, 0.4, 0.97));
	mixed = (sig * (1 - space * 0.4)) + wet;

	Out.ar(0, mixed * amp);
}).add;
)

(
~drone = Synth(\droneJI, [
	\amp, 0.35,
	\freq, 55,
	\fadeRate, 0.3,
	\spread, 1.0,
	\brightness, 0.35,
	\space, 0.45,
	\drift, 0.02,
]);
)

// --- LIVE CONTROL ------------------------------------------------------

// Speed of harmonic fading in/out — this is probably your main "fix":
~drone.set(\fadeRate, 0.6);   // noticeably faster swelling
~drone.set(\fadeRate, 0.15);  // slow, meditative

// How many of the 10 just-intonation partials are active at once:
~drone.set(\spread, 0.5);     // sparser, fewer intervals
~drone.set(\spread, 1.0);     // full lush chord potential

~drone.set(\brightness, 0.6);
~drone.set(\space, 0.7);

// Change the root note — try these for different characters:
~drone.set(\freq, 55);    // A1
~drone.set(\freq, 49);    // G1
~drone.set(\freq, 36.7);  // D1

~drone.free;
