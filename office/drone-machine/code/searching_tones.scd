// =====================================================================
// SEARCHING TONES — ambient JI-attractor patch (from scratch)
//
// CONCEPT: two tones split symmetrically around a slowly wandering
// center pitch. The INTERVAL between them behaves like a ball rolling
// over a landscape with dips ("wells") at just-intonation ratios:
//   - random motion makes it wander/search
//   - when it drifts near a well, it gets pulled in and DWELLS there
//   - eventually noise energy kicks it back out to search again
// This is simulated as a physics loop (SuperCollider Routine, updates
// ~20x/sec) driving two smoothed oscillators — much lighter/airier
// than the drone machine, just 2 voices + reverb.
//
// HOW TO USE:
// 1. Run "Boot server" below.
// 2. Run the SynthDef block.
// 3. Run the "Start synth" block.
// 4. Run the "Start physics" block — this is what makes it move.
// 5. While playing, change ~noiseAmt, ~damping, etc. (see LIVE CONTROL)
//    and they take effect on the next tick, no restart needed.
// 6. To stop: run ~physics.stop; then ~tones.free;
// =====================================================================

s.boot;

// --- SynthDef: two smoothed sine tones + gentle filtering + reverb ---
(
SynthDef(\searchTones, {
	arg
	freq1 = 220, freq2 = 260,   // set live by the physics Routine each tick
	amp = 0.3,
	brightness = 0.4,           // filter openness
	roomSize = 0.6,
	pan1 = -0.3, pan2 = 0.3,    // gentle stereo separation, not hard-panned
	glideTime = 0.35,           // how smoothly it chases the Routine's updates
	limiterCeiling = 0.85,
	subSafetyFreq = 45;         // same speaker-safety habit as the drone patch

	var f1, f2, sig1, sig2, sig, filtFreq, wet, mixed;

	// Smooth out the Routine's stepwise updates into continuous glides.
	f1 = Lag3.kr(freq1, glideTime);
	f2 = Lag3.kr(freq2, glideTime);

	// Pure-ish sine core with a whisper of a soft harmonic for warmth,
	// each with its own slow independent amplitude breathing.
	sig1 = SinOsc.ar(f1) * 0.85 + (SinOsc.ar(f1 * 2) * 0.1);
	sig1 = sig1 * LFNoise1.kr(Rand(0.03, 0.06)).range(0.75, 1.0);

	sig2 = SinOsc.ar(f2) * 0.85 + (SinOsc.ar(f2 * 2) * 0.1);
	sig2 = sig2 * LFNoise1.kr(Rand(0.03, 0.06)).range(0.75, 1.0);

	sig1 = Pan2.ar(sig1, pan1 + LFNoise2.kr(0.03).range(-0.1, 0.1));
	sig2 = Pan2.ar(sig2, pan2 + LFNoise2.kr(0.03).range(-0.1, 0.1));

	sig = sig1 + sig2;

	filtFreq = (brightness * 4000 + 400) * LFNoise2.kr(0.02).range(0.85, 1.0);
	sig = LPF.ar(sig, filtFreq.clip(200, 8000));

	wet = FreeVerb2.ar(sig[0], sig[1], mix: roomSize, room: roomSize.linlin(0, 1, 0.5, 0.97));
	mixed = (sig * (1 - (roomSize * 0.3))) + (wet * 0.7);

	mixed = HPF.ar(mixed, subSafetyFreq);
	mixed = Limiter.ar(mixed * amp, limiterCeiling);

	Out.ar(0, mixed);
}).add;
)

// --- Start synth -------------------------------------------------------
(
~tones = Synth(\searchTones, [
	\freq1, 220, \freq2, 260,
	\amp, 0.3,
	\brightness, 0.4,
	\roomSize, 0.6,
	\glideTime, 0.35,
]);
)

// --- Physics knobs (live-tweakable — change these while it's running) ---
(
~centerBaseFreq = 240;   // the "home" pitch the center gravitates toward
~centerReversion = 0.05; // how strongly center pulls back to home (0-1, higher = tighter)
~centerNoiseAmt = 0.15;  // how much the center itself wanders (octave units)

~lowerBound = 0.0;       // interval search floor, in octaves (0 = unison)
~upperBound = 1.0;       // interval search ceiling, in octaves (1.0 = one octave)

~noiseAmt = 0.35;        // KNOB: random driving force — higher = more restless searching
~damping = 0.985;        // KNOB: velocity decay per tick — lower = settles faster/less momentum
~tickDt = 0.05;          // physics update interval in seconds (20Hz)

// Just-intonation wells: [position in octaves, depth (pull strength), width (catch radius)]
// Deeper/wider = more consonant = longer, more frequent dwelling.
~wells = [
	[0/12,          1.0,  0.025], // 1/1 unison
	[0.0959,        0.15, 0.012], // 16/15 min2
	[0.1699,        0.25, 0.015], // 9/8  maj2
	[0.2630,        0.45, 0.02 ], // 6/5  min3
	[0.3219,        0.55, 0.02 ], // 5/4  maj3
	[0.4150,        0.6,  0.02 ], // 4/3  P4
	[0.5425,        0.1,  0.01 ], // 45/32 tritone (shallow — mostly passes through)
	[0.5850,        0.8,  0.025], // 3/2  P5
	[0.6781,        0.4,  0.02 ], // 8/5  min6
	[0.7370,        0.45, 0.02 ], // 5/3  maj6
	[0.8480,        0.2,  0.015], // 9/5  min7
	[0.9070,        0.25, 0.015], // 15/8 maj7
	[1.0,           1.0,  0.025], // 2/1  octave
];
)

// --- Start physics -------------------------------------------------------
(
~pos = 0.3;   // current interval, in octaves
~vel = 0.0;   // current interval velocity
~centerLog = ~centerBaseFreq.log2;

~physics = Routine({
	loop {
		var force, centerBaseLog, d, gauss;

		// --- interval physics: random search + attraction to JI wells ---
		force = 0;
		~wells.do { |w|
			d = ~pos - w[0];
			force = force - (w[1] * d / (w[2] ** 2) * exp(d.squared.neg / (2 * (w[2] ** 2))));
		};
		gauss = (Array.fill(12, { 1.0.rand2 }).sum) * (1/12).sqrt; // approx gaussian via CLT
		force = force + (gauss * ~noiseAmt);

		~vel = (~vel + (force * ~tickDt)) * ~damping;
		~pos = ~pos + (~vel * ~tickDt);

		// reflecting boundaries, small energy loss on bounce
		if (~pos < ~lowerBound) { ~pos = ~lowerBound + (~lowerBound - ~pos); ~vel = ~vel.neg * 0.6 };
		if (~pos > ~upperBound) { ~pos = ~upperBound - (~pos - ~upperBound); ~vel = ~vel.neg * 0.6 };

		// --- center pitch: slow independent wander around a home base ---
		centerBaseLog = ~centerBaseFreq.log2;
		~centerLog = ~centerLog
			+ ((centerBaseLog - ~centerLog) * ~centerReversion * ~tickDt)
			+ ((1.0.rand2) * ~centerNoiseAmt * ~tickDt.sqrt);

		// --- convert to actual frequencies, symmetric split around center ---
		~freq1 = 2.pow(~centerLog - (~pos / 2));
		~freq2 = 2.pow(~centerLog + (~pos / 2));

		~tones.set(\freq1, ~freq1, \freq2, ~freq2);

		~tickDt.wait;
	}
}).play(AppClock);
)

// --- LIVE CONTROL ----------------------------------------------------------

// Search restlessness:
~noiseAmt = 0.6;   // more agitated/wandering, less time spent settled
~noiseAmt = 0.15;  // calmer, dwells longer once it finds a ratio

// How "sticky" consonant intervals are — try widening/deepening a favorite:
~wells[7] = [0.5850, 1.2, 0.04]; // make the perfect 5th much stickier/wider catch

// Move the "home" register:
~centerBaseFreq = 180;  // lower, warmer
~centerBaseFreq = 350;  // higher, airier

// Synth-side controls (same as before):
~tones.set(\roomSize, 0.8);     // bigger, more ambient space
~tones.set(\brightness, 0.6);   // more open/airy tone
~tones.set(\glideTime, 0.6);    // slower, more liquid glides between physics updates
~tones.set(\amp, 0.2);

// --- Stop --------------------------------------------------------------
~physics.stop;
~tones.free;
