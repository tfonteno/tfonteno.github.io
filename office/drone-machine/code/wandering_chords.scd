// =====================================================================
// WANDERING CHORDS — ambient 3-tone progression (from scratch)
//
// CONCEPT: every chord change is a fresh set of NOTE ATTACKS (no
// pitch sliding/portamento at all) — three tones spread across wide
// registers for a grand/open voicing, each one independently rolling
// a timbre (mostly warm pad, sometimes brassy, occasionally bell-like)
// and its own vibrato depth (so it's calm most of the time, wobbly on
// some notes). Notes overlap and ring out through a shared reverb
// return as the chord changes underneath, giving a loose, "just
// wandering through colors" background wash. A separate sparse layer
// adds random bell-like accents on top.
//
// HOW TO USE:
// 1. Run "Boot server".
// 2. Run "SynthDefs + FX setup" — creates the shared reverb bus/synth.
// 3. Run "Start chord wandering" — begins the chord progression.
// 4. Run "Start random accents" — adds the sparkle layer.
// 5. Tweak ~ variables any time (LIVE CONTROL) — takes effect on the
//    next chord/accent, no restart needed.
// 6. To stop: ~chordRoutine.stop; ~accentRoutine.stop; ~voiceGroup.free; ~fx.free;
// =====================================================================

s.boot;

// --- SynthDefs + FX setup ------------------------------------------------
(
// One flexible voice: warm pad / brass swell / bell pluck, chosen per note.
SynthDef(\chordVoice, {
	arg
	freq = 220, amp = 0.25,
	attackT = 2, decayT = 3, sustainLevel = 0.7, sustainDur = 15, releaseT = 8,
	voiceType = 0,             // 0 = warm, 1 = brass, 2 = bell (chosen per note)
	vibratoRate = 4, maxVibratoDepth = 0.15, // depth in semitones; randomized per note
	brightness = 0.5, pan = 0, out = 0;

	var env, vibDepth, vib, f;
	var warmSig, brassSig, brassFiltEnv, bellSig, sig;

	env = EnvGen.kr(
		Env.new([0, 1, sustainLevel, sustainLevel, 0],
			[attackT, decayT, sustainDur, releaseT], curve: \sine),
		doneAction: 2
	);

	// Vibrato depth is fixed per-note at spawn — some notes come out
	// nearly still, others noticeably wobbly. That's the "wobbly at
	// times" quality, without any single constant wobble.
	vibDepth = Rand(0, maxVibratoDepth);
	vib = SinOsc.kr(vibratoRate * Rand(0.8, 1.2)).range(vibDepth.neg, vibDepth);
	f = freq * (2 ** (vib / 12));

	// --- warm pad: detuned sine pair + soft triangle ---
	warmSig = (SinOsc.ar(f * (2 ** (2/1200))) + SinOsc.ar(f * (2 ** (-2/1200)))) * 0.5;
	warmSig = (warmSig * 0.8) + (LFTri.ar(f) * 0.2);
	warmSig = LPF.ar(warmSig, (brightness * 3000) + 500);

	// --- brass: sawtooth pair through a filter that swells with the
	// envelope — the classic synth-brass "wah" attack character ---
	brassFiltEnv = EnvGen.kr(Env.new([0.3, 1, 0.7, 0.7, 0.15],
		[attackT, decayT, sustainDur, releaseT]));
	brassSig = Saw.ar(f) + (Saw.ar(f * 1.005) * 0.5);
	brassSig = RLPF.ar(brassSig, (300 + (brassFiltEnv * ((brightness * 4000) + 800))).clip(200, 6000), 0.3) * 0.6;

	// --- bell: sine + inharmonic partials, quicker natural decay feel ---
	bellSig = (SinOsc.ar(f) * 0.7) + (SinOsc.ar(f * 2.756) * 0.2) + (SinOsc.ar(f * 4.1) * 0.1);
	bellSig = bellSig * 0.7;

	sig = Select.ar(voiceType, [warmSig, brassSig, bellSig]);
	sig = Pan2.ar(sig * env * amp, pan);

	Out.ar(out, sig);
}).add;

// Shared FX return: everything above sends here — one lush shared
// reverb instead of N separate ones, plus a light distant echo,
// gentle overall warmth/saturation, and the speaker-safety net.
SynthDef(\chordFX, {
	arg
	in = 0,
	roomSize = 0.85,
	echoAmt = 0.25, echoTime = 1.8,
	saturation = 0.15,
	masterAmp = 1.0,
	limiterCeiling = 0.85,
	subSafetyFreq = 40;

	var sig, echoL, echoR, wet, mixed, sat;
	sig = In.ar(in, 2);

	echoL = Mix(Array.fill(3, { |i| DelayC.ar(sig[0], 10, echoTime * (i + 1)) * (0.5 ** (i + 1)) })) * echoAmt;
	echoR = Mix(Array.fill(3, { |i| DelayC.ar(sig[1], 10, (echoTime * 1.3) * (i + 1)) * (0.5 ** (i + 1)) })) * echoAmt;
	sig = [sig[0] + echoL, sig[1] + echoR];

	wet = GVerb.ar(
		Mix(sig) * 0.5,
		roomsize: roomSize.linlin(0, 1, 30, 250),
		revtime: roomSize.linlin(0, 1, 4, 16),
		damping: 0.45, drylevel: 0, earlyreflevel: 0.3, taillevel: 0.65,
	);
	mixed = sig + (wet * 0.8);

	sat = (mixed * (1 + (saturation * 3))).tanh;
	mixed = (mixed * (1 - saturation)) + (sat * saturation);

	mixed = HPF.ar(mixed, subSafetyFreq);
	mixed = Limiter.ar(mixed * masterAmp, limiterCeiling);

	Out.ar(0, mixed);
}).add;
)

(
~reverbBus = Bus.audio(s, 2);
~voiceGroup = Group.head(s);
~fx = Synth.after(~voiceGroup, \chordFX, [
	\in, ~reverbBus,
	\roomSize, 0.85,
	\echoAmt, 0.25,
	\echoTime, 1.8,
	\saturation, 0.15,
	\masterAmp, 0.4,
]);
)

// --- Chord palette: 3-tone chords, deliberately varied in color -----------
(
~chordPalette = [
	[[1, 5/4, 3/2],   "Major"],
	[[1, 6/5, 3/2],   "Minor"],
	[[1, 9/8, 3/2],   "Sus2"],
	[[1, 4/3, 3/2],   "Sus4"],
	[[1, 4/3, 16/9],  "Quartal stack"],
	[[1, 9/8, 5/4],   "Open (no 5th)"],
	[[1, 6/5, 9/5],   "Minor7-flavor"],
	[[1, 5/4, 15/8],  "Major7-flavor"],
	[[1, 45/32, 3/2], "Lydian (#4)"],
	[[1, 3/2, 2],     "Open 5th + octave"],
];
)

// --- Wandering knobs (live-tweakable) ---------------------------------
(
~homeRootFreq = 90;      // "home" pitch center — kept modest, not deep sub
~rootDriftRange = 0.3;   // how far the root can wander from home, in octaves
~rootStepAmt = 0.08;     // how big a step each new chord can take

~chordDurMin = 20;       // KNOB: shortest time a chord holds, seconds
~chordDurMax = 40;       // KNOB: longest time a chord holds, seconds

~accentChance = 0.4;     // KNOB: chance a given accent "slot" actually fires
~accentGapMin = 3;       // KNOB: min seconds between accent opportunities
~accentGapMax = 10;      // KNOB: max seconds between accent opportunities
)

// --- Start chord wandering -------------------------------------------------
(
~currentRootLog = ~homeRootFreq.log2;
~currentChordFreqs = [90, 112.5, 135];

~chordRoutine = Routine({
	var lastIdx = -1;
	loop {
		var idx, entry, ratios, label, chordDur, root, regOffsets, freqs;

		idx = ~chordPalette.size.rand;
		if (idx == lastIdx) { idx = (idx + 1) % ~chordPalette.size };
		lastIdx = idx;
		entry = ~chordPalette[idx];
		ratios = entry[0]; label = entry[1];

		~currentRootLog = (~currentRootLog + (1.0.rand2 * ~rootStepAmt)).clip(
			~homeRootFreq.log2 - ~rootDriftRange,
			~homeRootFreq.log2 + ~rootDriftRange
		);
		root = 2 ** ~currentRootLog;

		chordDur = rrand(~chordDurMin, ~chordDurMax);
		regOffsets = ([0, 1, 2.3] + [0, rrand(-0.3, 0.3), rrand(-0.3, 0.3)]).scramble;
		freqs = [];

		3.do({ |i|
			var f, r, voiceType, attackT, decayT, releaseT, dur, sustainLevel;

			f = root * ratios[i] * (2 ** regOffsets[i]);
			freqs = freqs.add(f);

			r = 1.0.rand;
			voiceType = if (r < 0.6) { 0 } { if (r < 0.85) { 1 } { 2 } };

			if (voiceType == 2) {
				dur = rrand(8, 20);
				attackT = rrand(0.05, 0.2);
				decayT = rrand(1, 3);
				releaseT = rrand(3, 8);
			} {
				dur = chordDur;
				attackT = rrand(1.5, 4);
				decayT = rrand(2, 5);
				releaseT = rrand(6, 15);
			};
			sustainLevel = rrand(0.55, 0.8);

			Synth(\chordVoice, [
				\freq, f, \amp, rrand(0.18, 0.28),
				\attackT, attackT, \decayT, decayT,
				\sustainLevel, sustainLevel,
				\sustainDur, (dur - attackT - decayT - releaseT).max(0.5),
				\releaseT, releaseT,
				\voiceType, voiceType,
				\pan, rrand(-0.6, 0.6),
				\brightness, rrand(0.3, 0.7),
				\out, ~reverbBus,
			], ~voiceGroup);
		});

		~currentChordFreqs = freqs;
		("Chord: " ++ label).postln;

		chordDur.wait;
	}
}).play(AppClock);
)

// --- Start random accents ---------------------------------------------
(
~accentRoutine = Routine({
	loop {
		rrand(~accentGapMin, ~accentGapMax).wait;
		if (1.0.rand < ~accentChance) {
			var f = ~currentChordFreqs.choose * ([1, 2, 0.5].choose);
			Synth(\chordVoice, [
				\freq, f, \amp, rrand(0.08, 0.16),
				\attackT, rrand(0.02, 0.08), \decayT, rrand(1, 2.5),
				\sustainLevel, 0.0, \sustainDur, 0.1, \releaseT, rrand(2, 6),
				\voiceType, 2,
				\pan, rrand(-0.8, 0.8),
				\brightness, rrand(0.4, 0.8),
				\out, ~reverbBus,
			], ~voiceGroup);
		};
	}
}).play(AppClock);
)

// --- LIVE CONTROL ----------------------------------------------------------

~chordDurMin = 30; ~chordDurMax = 60;   // slower-moving, more spacious
~accentChance = 0.7;                     // busier sparkle layer
~accentChance = 0.15;                    // sparser, more occasional

~fx.set(\roomSize, 0.95);                // even bigger reverb
~fx.set(\echoAmt, 0.4);                  // more distant-echo character
~fx.set(\saturation, 0.25);              // warmer/more driven

~rootDriftRange = 0.15;                  // tighter tonal wandering
~rootDriftRange = 0.5;                   // wider — walks further tonally

// --- Stop --------------------------------------------------------------
~chordRoutine.stop;
~accentRoutine.stop;
~voiceGroup.free;
~fx.free;
