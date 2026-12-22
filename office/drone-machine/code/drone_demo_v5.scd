// =====================================================================
// DRONE SYNTH DEMO v5
// Fixes:
//  - Echo garbling: replaced feedback CombL with static, non-feedback
//    tapped delays (clean on continuous/sustained material).
//  - Full 12-tone just-intonation scale (all semitone-equivalents),
//    not just the "easy" consonant intervals.
//  - Root now continuously drifts +/- up to half an octave (in
//    addition to the occasional discrete "key change" jumps).
// =====================================================================

s.boot;

(
SynthDef(\droneJourney2, {
	arg
	amp = 0.35,
	freq = 55,
	fadeRate = 0.25,
	spread = 1.0,
	brightness = 0.35,
	microDrift = 0.02,      // renamed from "drift" — tiny per-voice wobble, NOT root drift
	pan = 0,

	subAmt = 0.4,
	roomSize = 0.85,
	shimmer = 0.3,
	accentDensity = 0.08,

	keyChangeRate = 0.005,
	keyChangeGlide = 20,

	// --- NEW: continuous root drift ---
	rootDriftAmt = 0.5,     // KNOB: max drift range in OCTAVES, 0.5 = +/- half octave
	rootDriftRate = 0.003,  // KNOB: how fast it wanders (very low = minutes per cycle)

	// --- Rebuilt echo: clean static taps, no feedback resonance ---
	echoTime = 4.5,         // KNOB: spacing between taps, in seconds
	echoFeedback = 0.5,     // KNOB: decay ratio between successive taps (0-0.85ish)
	echoAmt = 0.3;          // KNOB: overall echo level

	var ratios, rootRatioChoices, keyTrig, keyRatio, rootDriftLfo, actualRoot;
	var voices, sig, sub, filtFreq, accent, core;
	var verbBus, wet, shimmerSig;
	var numTaps, echoL, echoR, mixed;

	// --- FULL 12-tone just intonation scale (all semitone-equivalents) ---
	ratios = [
		1/1,    // unison
		16/15,  // minor 2nd
		9/8,    // major 2nd
		6/5,    // minor 3rd
		5/4,    // major 3rd
		4/3,    // perfect 4th
		45/32,  // tritone
		3/2,    // perfect 5th
		8/5,    // minor 6th
		5/3,    // major 6th
		9/5,    // minor 7th
		15/8,   // major 7th
		2/1     // octave
	];

	// --- Discrete "key changes": occasional jumps to a related step ---
	rootRatioChoices = [1/1, 9/8, 6/5, 4/3, 3/2, 8/5];
	keyTrig = Dust.kr(keyChangeRate) + Impulse.kr(0);
	keyRatio = Demand.kr(keyTrig, 0, Drand(rootRatioChoices, inf));
	keyRatio = Lag3.kr(keyRatio, keyChangeGlide);

	// --- NEW: continuous slow drift, +/- rootDriftAmt octaves, on top of key changes ---
	rootDriftLfo = LFNoise2.kr(rootDriftRate).range(rootDriftAmt.neg, rootDriftAmt);
	actualRoot = freq * keyRatio * (2 ** rootDriftLfo);

	voices = Array.fill(ratios.size, { |i|
		var ratio, oscFreq, env, driftLfo, tone, fadeSpeed;
		ratio = ratios[i];
		oscFreq = actualRoot * ratio;
		driftLfo = LFNoise2.kr(Rand(0.03, 0.09)).range(-1, 1) * microDrift;
		oscFreq = oscFreq * (2 ** (driftLfo / 12));
		fadeSpeed = fadeRate * Rand(0.4, 1.6);
		env = LFNoise1.kr(fadeSpeed).range(0, 1).max(0).pow(3);
		tone = SinOsc.ar(oscFreq) * env * (1 / (i + 1)).sqrt;
		tone = tone * (spread > (i / ratios.size));
		tone
	});
	sig = Mix(voices) * 0.45; // slightly lower since we now have 13 voices, not 10

	sub = SinOsc.ar(actualRoot / 4) * LFNoise1.kr(0.05).range(0.5, 1).pow(2) * subAmt;
	sig = sig + sub;

	filtFreq = (brightness * 5000 + 300) * LFNoise2.kr(0.015).range(0.6, 1.05);
	sig = LPF.ar(sig, filtFreq.clip(80, 10000));

	accent = {
		var trig, accentFreq, accentEnv;
		trig = Dust.kr(accentDensity);
		accentFreq = actualRoot * (ratios ++ [5/2, 8/3, 3/1]).choose;
		accentEnv = EnvGen.kr(Env.perc(0.01, TRand.kr(2.0, 6.0, trig)), trig);
		SinOsc.ar(accentFreq * 2) * accentEnv * 0.15;
	}.value;

	core = sig + accent; // mono core, pre-delay/reverb

	// --- Clean tapped delay (no feedback loop = no resonant garbling) ---
	// 3 static taps per channel, each quieter than the last (echoFeedback
	// sets the decay ratio between taps). L and R use different spacing
	// so the taps never line up = width without a synced "ping-pong" feel.
	numTaps = 3;
	echoL = Mix(Array.fill(numTaps, { |i|
		DelayC.ar(core, 40, echoTime * (i + 1)) * (echoFeedback ** (i + 1))
	})) * echoAmt;
	echoR = Mix(Array.fill(numTaps, { |i|
		DelayC.ar(core, 40, (echoTime * 1.37) * (i + 1)) * (echoFeedback ** (i + 1))
	})) * echoAmt;

	sig = [
		(core * 0.6) + echoL,
		(core * 0.6) + echoR,
	];

	sig = Balance2.ar(sig[0], sig[1], pan + LFNoise2.kr(0.04).range(-0.2, 0.2));

	verbBus = Mix(sig) * 0.5;
	wet = GVerb.ar(
		verbBus,
		roomsize: roomSize.linlin(0, 1, 20, 300),
		revtime: roomSize.linlin(0, 1, 3, 18),
		damping: 0.4,
		drylevel: 0,
		earlyreflevel: 0.3,
		taillevel: 0.6,
	);

	shimmerSig = PitchShift.ar(wet, 0.2, 2.99, 0.01, 0.02) * shimmer;
	shimmerSig = FreeVerb.ar(shimmerSig, mix: 0.6, room: 0.9);

	mixed = sig + (wet * 0.6) + shimmerSig;

	Out.ar(0, mixed * amp);
}).add;
)

(
~drone = Synth(\droneJourney2, [
	\amp, 0.35,
	\freq, 55,
	\fadeRate, 0.25,
	\spread, 1.0,
	\brightness, 0.35,
	\microDrift, 0.02,
	\subAmt, 0.4,
	\roomSize, 0.85,
	\shimmer, 0.3,
	\accentDensity, 0.08,
	\keyChangeRate, 0.005,
	\keyChangeGlide, 20,
	\rootDriftAmt, 0.5,
	\rootDriftRate, 0.003,
	\echoTime, 4.5,
	\echoFeedback, 0.5,
	\echoAmt, 0.3,
]);
)

// --- LIVE CONTROL ---------------------------------------------------------

// Root drift range/speed:
~drone.set(\rootDriftAmt, 0.5);   // full +/- half octave wander
~drone.set(\rootDriftAmt, 0.1);   // subtle, closer to a fixed root
~drone.set(\rootDriftRate, 0.001); // very slow, minutes per full cycle
~drone.set(\rootDriftRate, 0.01);  // faster, more noticeable wandering

// Echo (now clean, no garbling):
~drone.set(\echoTime, 6);
~drone.set(\echoFeedback, 0.65);  // more/longer-decaying taps
~drone.set(\echoAmt, 0.5);

~drone.free;
