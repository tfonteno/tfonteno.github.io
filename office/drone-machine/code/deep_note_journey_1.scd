// =====================================================================
// DEEP NOTE JOURNEY — ambient chord-swarm patch (from scratch)
//
// CONCEPT (THX Deep Note style): 24 individual voices, each on its own
// slow independent glide (portamento), converging onto a target CHORD.
// It dwells there, then the whole swarm sweeps on to the NEXT chord in
// a sequence — some chords sparse/fragile, some huge/massive. The
// chord list is finite so it will loop eventually, but a slow "mega
// root" drift and a separate far-lagging undertone layer keep it
// quietly evolving underneath so no two passes feel identical.
//
// "Valley/distance" character comes from: a short pre-delay before
// anything reaches the reverb, several darkening (low-passed) echo
// taps simulating sound bouncing off distant walls, and one large
// diffuse reverb tail.
//
// Kept WARM (sine+triangle blend, gentle detuning) and SOFT (slow
// amplitude fades, no hard attacks), and LESS SUB-HEAVY than the
// earlier patches — voices mostly live in mid-low range, not deep
// sub, plus the same HPF+Limiter speaker-safety net as before.
//
// HOW TO USE:
// 1. Run "Boot server".
// 2. Run the SynthDef block.
// 3. Run "Start synth".
// 4. Run "Start journey" — this is what makes it move through chords.
// 5. Adjust ~ variables anytime (LIVE CONTROL section) — routine reads
//    them fresh on each chapter, no restart needed.
// 6. To stop: ~journey.stop; ~voice.free;
// =====================================================================

s.boot;

// --- SynthDef: 24-voice swarm + distance/valley effects --------------
(
SynthDef(\deepNoteJourney, {
	arg
	freqArray = #[55, 82.5, 110, 137.5, 165, 192.5, 220, 247.5,
		275, 302.5, 330, 357.5, 385, 412.5, 440, 467.5,
		495, 522.5, 550, 577.5, 605, 632.5, 660, 687.5],
	ampArray = #[1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1],
	glideTimes = #[20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20],
	masterAmp = 0.3,
	brightness = 0.35,
	roomSize = 0.85,
	preDelay = 0.4,
	echoTime = 2.5,
	echoDecay = 0.55,
	echoAmt = 0.4,
	underAmt = 0.3,
	underLagTime = 140,
	limiterCeiling = 0.85,
	subSafetyFreq = 40;

	var voices, core, filtFreq;
	var underRoot, under;
	var echoL, echoR, sig, wet, mixed;
	var numTaps;

	// --- The swarm: 24 warm, gently detuned, independently-gliding voices ---
	voices = Array.fill(24, { |i|
		var f, a, o1, o2, tri, tone, panPos;
		f = Lag3.kr(freqArray[i], glideTimes[i]);
		a = Lag3.kr(ampArray[i], glideTimes[i] * 0.6);

		// subtle detuned pair = warmth/chorus, not harsh single sine
		o1 = SinOsc.ar(f * (2 ** (3 / 1200)));
		o2 = SinOsc.ar(f * (2 ** (-3 / 1200)));
		tri = LFTri.ar(f) * 0.15; // soft harmonic content for warmth

		tone = (((o1 + o2) * 0.5) * 0.85) + tri;
		panPos = Rand(-0.7, 0.7); // fixed per-voice spatial spread, set once per Synth
		Pan2.ar(tone * a, panPos)
	});

	core = Mix(voices) * 0.09; // empirical level so 24 voices sit well before FX

	filtFreq = (brightness * 4500 + 500) * LFNoise2.kr(0.015).range(0.85, 1.0);
	core = LPF.ar(core, filtFreq.clip(300, 8000));

	// --- Undertone: a slow, low pedal layer that lags FAR behind the
	// swarm's lowest voice — this is the "slowly evolving undertone."
	// It never snaps to a new chord; it's still catching up to the
	// PREVIOUS one while the swarm has already moved on.
	underRoot = Lag3.kr(freqArray[0] * 0.5, underLagTime);
	under = (SinOsc.ar(underRoot) * 0.7) + (SinOsc.ar(underRoot * 1.5) * 0.3);
	under = LPF.ar(under, 350) * underAmt;
	core = core + under;

	// --- Distance: brief predelay before anything reaches the ear ---
	core = DelayN.ar(core, 1.0, preDelay);

	// --- Valley echo: darkening, decaying static taps (no feedback
	// resonance — same lesson as the drone patch's echo fix) ---
	numTaps = 4;
	echoL = Mix(Array.fill(numTaps, { |i|
		var tap = DelayC.ar(core, 25, echoTime * (i + 1));
		tap = LPF.ar(tap, 4500 - (i * 900));
		tap * (echoDecay ** (i + 1))
	})) * echoAmt;
	echoR = Mix(Array.fill(numTaps, { |i|
		var tap = DelayC.ar(core, 25, (echoTime * 1.3) * (i + 1));
		tap = LPF.ar(tap, 4500 - (i * 900));
		tap * (echoDecay ** (i + 1))
	})) * echoAmt;

	sig = [(core * 0.7) + echoL, (core * 0.7) + echoR];

	wet = GVerb.ar(
		Mix(sig) * 0.5,
		roomsize: roomSize.linlin(0, 1, 40, 300),
		revtime: roomSize.linlin(0, 1, 5, 20),
		damping: 0.5,
		drylevel: 0,
		earlyreflevel: 0.25,
		taillevel: 0.65,
	);

	mixed = sig + (wet * 0.7);

	mixed = HPF.ar(mixed, subSafetyFreq);
	mixed = Limiter.ar(mixed * masterAmp, limiterCeiling);

	Out.ar(0, mixed);
}).add;
)

// --- Start synth ---------------------------------------------------------
(
~voice = Synth(\deepNoteJourney, [
	\masterAmp, 0.3,
	\brightness, 0.35,
	\roomSize, 0.85,
	\preDelay, 0.4,
	\echoTime, 2.5,
	\echoDecay, 0.55,
	\echoAmt, 0.4,
	\underAmt, 0.3,
	\underLagTime, 140,
]);
)

// --- Chord book: the "laundry list" of destinations, fragile -> massive ---
// Each entry: [ratios (relative to root), density 0-1 (fraction of the
// 24 voices left audible — low = fragile/sparse, 1 = full/massive),
// spreadOctaves (how many octaves the voices fan out across), label]
(
~chordBook = [
	[[1, 3/2, 2],                              0.3, 2, "Genesis (open 5th, fragile)"],
	[[1, 5/4, 3/2, 2, 5/2],                    0.55, 3, "Rising (major, filling in)"],
	[[1, 5/4, 3/2, 2, 5/2, 3, 15/4, 4],        1.0, 5, "Convergence (massive major)"],
	[[1, 4/3, 3/2, 2, 8/3],                    0.6, 3, "Suspension (sus4, unresolved)"],
	[[1, 6/5, 3/2, 2, 12/5],                   0.7, 3, "Shadow (minor-tinged)"],
	[[1, 2],                                   0.2, 4, "Fragile Echo (near-empty)"],
	[[1, 5/4, 3/2, 15/8, 2, 5/2, 15/4],        0.85, 4, "Resolution (warm major7)"],
	[[1, 9/8, 5/4, 4/3, 3/2, 5/3, 2],          1.0, 5, "Vast (wide, full cluster)"],
];
)

// --- Journey knobs (live-tweakable) ---------------------------------------
(
~baseRootFreq = 65;      // "home" root — kept modest, not deep sub (try 50-100)
~megaRootDriftAmt = 0.08;  // how far the OVERALL root wanders across many chapters, in octaves
~megaRootStep = 0.01;      // how much it can nudge per chapter (small = very gradual)

~sweepTimeBase = 30;     // KNOB: base seconds for the swarm to glide to a new chord
~sweepVariance = 0.4;    // KNOB: +/- random variation per voice (0-1, as fraction of sweepTimeBase)
~holdTime = 25;          // KNOB: seconds to dwell on the landed chord before moving on
)

// --- Start journey ---------------------------------------------------------
(
~chapterIndex = 0;
~baseRootLog = ~baseRootFreq.log2;

~journey = Routine({
	loop {
		var chord, ratios, density, spreadOctaves, label;
		var numVoices, m, targetFreqs, targetAmps, glides, activeFlags, sortedIdx;
		var root, maxGlide, gaussSmall;

		chord = ~chordBook[~chapterIndex % ~chordBook.size];
		ratios = chord[0]; density = chord[1]; spreadOctaves = chord[2]; label = chord[3];

		// slow overall root drift, small step per chapter, gently bounded
		gaussSmall = ((1.0.rand2) * ~megaRootStep);
		~baseRootLog = (~baseRootLog + gaussSmall).clip(
			~baseRootFreq.log2 - ~megaRootDriftAmt,
			~baseRootFreq.log2 + ~megaRootDriftAmt
		);
		root = 2.pow(~baseRootLog);

		numVoices = 24;
		m = ratios.size;

		// assign each voice a ratio + octave layer, spread across spreadOctaves
		targetFreqs = Array.fill(numVoices, { |i|
			var group, copy, totalCopies, offset;
			group = i % m;
			copy = i div: m;
			totalCopies = (numVoices / m).ceil;
			offset = if(totalCopies > 1) {
				(copy - ((totalCopies - 1) / 2)) * (spreadOctaves / (totalCopies - 1))
			} { 0 };
			root * ratios[group] * (2 ** offset)
		});

		// pick which voices stay audible based on density — favor voices
		// closest to the root (offset near 0) for sparser/"fragile" chords
		sortedIdx = (0..numVoices - 1).sort({ |a, b|
			(targetFreqs[a] / root).log2.abs < (targetFreqs[b] / root).log2.abs
		});
		activeFlags = Array.fill(numVoices, { 0 });
		sortedIdx.keep((numVoices * density).round.asInteger.max(1)).do({ |idx| activeFlags[idx] = 1 });

		targetAmps = Array.fill(numVoices, { |i| activeFlags[i] * rrand(0.8, 1.0) });

		glides = Array.fill(numVoices, { ~sweepTimeBase * (1 + (1.0.rand2 * ~sweepVariance)) });
		maxGlide = glides.maxItem;

		("Chapter " ++ ~chapterIndex ++ ": " ++ label).postln;

		~voice.set(\freqArray, targetFreqs, \ampArray, targetAmps, \glideTimes, glides);

		(maxGlide + ~holdTime).wait;

		~chapterIndex = ~chapterIndex + 1;
	}
}).play(AppClock);
)

// --- LIVE CONTROL ----------------------------------------------------------

~sweepTimeBase = 45;   // slower, more glacial sweeps between chords
~holdTime = 40;        // longer dwell on each landed chord

~voice.set(\roomSize, 0.95);   // even bigger valley
~voice.set(\preDelay, 0.7);    // sounds further away before it arrives
~voice.set(\echoAmt, 0.55);    // more prominent distant echoes
~voice.set(\underAmt, 0.5);    // more present slow undertone
~voice.set(\underLagTime, 240); // undertone evolves even more glacially
~voice.set(\brightness, 0.25); // darker/warmer overall

// Add or edit chords in ~chordBook any time — takes effect next chapter.

// --- Stop --------------------------------------------------------------
~journey.stop;
~voice.free;
