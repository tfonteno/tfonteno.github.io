// =====================================================================
// DRONE SYNTH DEMO v4 — Journey version
// Adds: slow asymmetric stereo delay/echo for width,
//       slowly evolving root note ("key changes") every few minutes
//       with smooth glides between them instead of static drone.
//
// NOTE: needs the bigger RT memory fix from before:
//   s.options.memSize = 2**19; s.reboot;
// (run that BEFORE booting, then re-run the SynthDef + Synth blocks)
// =====================================================================

s.boot;

(
SynthDef(\droneJourney, {
	arg
	amp = 0.35,
	freq = 55,           // tonic / home root
	fadeRate = 0.25,
	spread = 1.0,
	brightness = 0.35,
	drift = 0.02,
	pan = 0,

	subAmt = 0.4,
	roomSize = 0.85,
	shimmer = 0.3,
	accentDensity = 0.08,

	// --- NEW: journey knobs ---
	keyChangeRate = 0.005,  // KNOB: avg. root changes per second (0.005 = ~once per 3-4 min)
	keyChangeGlide = 20,    // KNOB: seconds to glide smoothly into the new root
	echoTime = 4.5,         // KNOB: base echo delay time in seconds
	echoFeedback = 0.35,    // KNOB: how many times the echo repeats/decays (0-1, keep <0.6 to avoid runaway)
	echoAmt = 0.3;          // KNOB: how loud the echoed copies are vs dry signal

	var ratios, rootRatioChoices, keyTrig, rootRatio, actualRoot;
	var voices, sig, sub, filtFreq, accent, core;
	var verbBus, wet, shimmerSig;
	var dryL, dryR, echoL, echoR, mixed;

	ratios = [1/1, 5/4, 4/3, 3/2, 5/3, 2/1, 9/4, 5/2, 8/3, 3/1];

	// --- Evolving root: picks a new related "key" every few minutes,
	// then glides smoothly into it (Lag3 = slow musical ease, not a jump).
	rootRatioChoices = [1/1, 9/8, 6/5, 4/3, 3/2, 8/5]; // related modal steps from tonic
	keyTrig = Dust.kr(keyChangeRate) + Impulse.kr(0); // +Impulse fires once at start
	rootRatio = Demand.kr(keyTrig, 0, Drand(rootRatioChoices, inf));
	rootRatio = Lag3.kr(rootRatio, keyChangeGlide);
	actualRoot = freq * rootRatio;

	// --- Main fading harmonic layer, now built on the evolving root ---
	voices = Array.fill(ratios.size, { |i|
		var ratio, oscFreq, env, driftLfo, tone, fadeSpeed;
		ratio = ratios[i];
		oscFreq = actualRoot * ratio;
		driftLfo = LFNoise2.kr(Rand(0.03, 0.09)).range(-1, 1) * drift;
		oscFreq = oscFreq * (2 ** (driftLfo / 12));
		fadeSpeed = fadeRate * Rand(0.4, 1.6);
		env = LFNoise1.kr(fadeSpeed).range(0, 1).max(0).pow(3);
		tone = SinOsc.ar(oscFreq) * env * (1 / (i + 1)).sqrt;
		tone = tone * (spread > (i / ratios.size));
		tone
	});
	sig = Mix(voices) * 0.5;

	sub = SinOsc.ar(actualRoot / 4) * LFNoise1.kr(0.05).range(0.5, 1).pow(2) * subAmt;
	sig = sig + sub;

	filtFreq = (brightness * 5000 + 300) * LFNoise2.kr(0.015).range(0.6, 1.05);
	sig = LPF.ar(sig, filtFreq.clip(80, 10000));

	accent = {
		var trig, accentFreq, accentEnv;
		trig = Dust.kr(accentDensity);
		accentFreq = actualRoot * (ratios ++ [4/1, 5/1, 6/1]).choose;
		accentEnv = EnvGen.kr(Env.perc(0.01, TRand.kr(2.0, 6.0, trig)), trig);
		SinOsc.ar(accentFreq * 2) * accentEnv * 0.15;
	}.value;

	core = sig + accent; // mono "core" signal, before panning/delay/reverb

	// --- Slow asymmetric stereo delay for width ---
	// Different times on L/R so echoes never sync up = wide, diffuse,
	// not a rhythmic ping-pong. Small time-modulation avoids metallic
	// comb-filter artifacts and keeps it feeling alive.
	dryL = core;
	dryR = core;

	echoL = CombL.ar(
		core, 8,
		echoTime * LFNoise2.kr(0.02).range(0.97, 1.03),
		echoTime * 2 * echoFeedback.linlin(0, 1, 0.5, 4)
	);
	echoR = CombL.ar(
		core, 8,
		(echoTime * 1.37) * LFNoise2.kr(0.023).range(0.97, 1.03), // different ratio = width
		echoTime * 2 * echoFeedback.linlin(0, 1, 0.5, 4)
	);

	sig = [
		(dryL * 0.5) + (echoL * echoAmt),
		(dryR * 0.5) + (echoR * echoAmt),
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
~drone = Synth(\droneJourney, [
	\amp, 0.35,
	\freq, 55,
	\fadeRate, 0.25,
	\spread, 1.0,
	\brightness, 0.35,
	\drift, 0.02,
	\subAmt, 0.4,
	\roomSize, 0.85,
	\shimmer, 0.3,
	\accentDensity, 0.08,
	\keyChangeRate, 0.005,
	\keyChangeGlide, 20,
	\echoTime, 4.5,
	\echoFeedback, 0.35,
	\echoAmt, 0.3,
]);
)

// --- LIVE CONTROL: journey knobs -----------------------------------------

~drone.set(\keyChangeRate, 0.02);   // faster wandering between "keys" (~every 50s)
~drone.set(\keyChangeRate, 0.002);  // very slow, ~once every 8 min

~drone.set(\keyChangeGlide, 40);    // long, imperceptible glide between roots
~drone.set(\keyChangeGlide, 5);     // faster, more noticeable shift

~drone.set(\echoTime, 7);           // longer, more spacious echoes
~drone.set(\echoFeedback, 0.5);     // echoes repeat/decay longer (careful above ~0.6)
~drone.set(\echoAmt, 0.5);          // more prominent echo in the mix
~drone.set(\echoAmt, 0.1);          // subtle width only

~drone.free;
