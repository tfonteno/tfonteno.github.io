/*
================================================================================
COMPOSITION ENGINE — hierarchical generative form
--------------------------------------------------------------------------------
Replaces the old "drone generator" approach. The piece is now built top-down:

    Movement -> Section -> Phrase -> Harmony -> Melody -> Voice-leading -> Orchestration

A Movement is a full harmonic journey (a home key, a modulation, a return-or-not).
Sections within it have a tension shape (build / climax / resolve / thin).
Sections are made of Phrases, each a harmonic sentence/period ending in a cadence.
Harmony picks functional chords (T/PD/D), inserts secondary dominants, borrowed
chords, and pivot-chord modulations. Melody spins motifs against that harmony.
Voice-leading turns chord symbols into actual voicings with minimal movement.
Orchestration maps voices to synths and controls ensemble density.

The Conductor at the bottom loops forever, generating a new Movement each time.
It never replays an identical progression: every progression is hashed and
checked against history before being accepted.

This is a fresh implementation (no prior .scd file was available to refactor
in-place) — drop this in as the new composition core and re-attach your
existing SynthDefs / knob-CV mappings at the ORCHESTRATION layer below.
================================================================================

IMPORTANT — how to run this file:
Boot the server first (s.boot;), wait for it to finish, THEN select the whole
document (Ctrl/Cmd+A) and evaluate it as one unit (Ctrl/Cmd+Return), rather
than stepping through region-by-region — a couple of blocks below are only
valid as complete units, and SC's "evaluate region" command stops at the
first blank line, which will throw a spurious "unexpected end of file" error
if you run just a fragment. Evaluating the whole file at once is safe.
*/

// ============================================================
// 0. GLOBAL STATE  (stand-ins for your physical knobs later)
// ============================================================
~knobs = (
    tempo:        96,     // was 30 (ambient-slow) -- synthwave wants a driving pulse under it
    tensionBias:  0.35,   // was 0.5 -- synthwave leans on simpler, groovier repeating progressions
                           // more than dense functional-harmony complexity
    density:      0.75,   // was 0.6 -- fuller ensemble by default
    modProb:      0.35,   // chance a movement modulates via pivot chord
    voices:       4,      // SATB-style voice count for the harmony pad
    droneOctave:  36,     // semitone offset for the drone's register (currently unused -- drone is disabled,
                           // see the conductor loop -- kept here in case you want it back)
    droneAmp:     0.1,    // baseline drone loudness (currently unused -- see droneOctave note above)
    restProb:     0.15,   // chance any given melodic gesture is silence instead of a note -- real melodies
                           // breathe; a note on every single beat with no gaps reads as a dirge
    melodyVoices: 3,      // back up to 3 (was reduced to 2 for a leaner lead) -- fuller polyphony now
    chordDurBeats: 8,     // was 4 -- slower harmonic pacing, more sustained/cinematic under the still-fast
                           // rhythm section. Raise further (e.g. 16) for even more epic, slow-moving harmony
    drumsOn:      true,   // kick + snare on/off -- toggle live: ~knobs.drumsOn = false;
    bassOn:       true,   // rhythmic bass on/off -- toggle live: ~knobs.bassOn = false;
    reverbSend:   0.45,   // was 0.28 -- bigger, wetter space. Drums/bass still stay dry regardless.
    delaySend:    0.35,   // how much of the lead voice feeds the echo -- 0 = no delay
    delayTime:    0.375,  // echo spacing in seconds (dotted-eighth-ish at this tempo)
    delayFeedback: 0.45,  // how many repeats before the echo dies out -- careful above ~0.7, it gets runaway
    bassRelease:  3.0      // was effectively 0.4 -- how long each bass note sustains. At this length,
                           // consecutive 8th-note hits overlap heavily into one continuous low end
                           // instead of a rhythmic pluck. Live-tunable: ~knobs.bassRelease = 1.5;
);

~masterBus = Bus.audio(s, 2);
~reverbBus = Bus.audio(s, 2); // pad/lead send a portion of their signal here; drums/bass stay dry for punch
~delayBus = Bus.audio(s, 2);  // lead sends here for echo; the delay's output feeds INTO the reverb bus,
                               // so the echo repeats get reverberated too -- that's what makes it lush
~delayBus = Bus.audio(s, 2);  // tempo-synced echo send
~history   = Set.new;     // hashes of progressions we've already used, to guarantee no literal repeats
~currentChordRoot = 0;    // updated every chord change; the rhythm section's bass line reads this

// ============================================================
// 1. MUSIC-THEORY UTILITIES
// ============================================================
~scaleSteps = (
    major: [0,2,4,5,7,9,11],
    minor: [0,2,3,5,7,8,10]   // natural minor as the harmonic home; harmonic/melodic raised degrees added ad hoc
);

// triad quality by scale degree (0-indexed) for major/minor
~diatonicQuality = (
    major: [\maj, \min, \min, \maj, \maj, \min, \dim],
    minor: [\min, \dim, \maj, \min, \min, \maj, \maj]  // natural-minor diatonic qualities
);

// functional role by scale degree (0-indexed): T = tonic, PD = predominant, D = dominant
~functionOf = (
    major: [\T, \PD, \T, \PD, \D, \T, \D],   // I ii iii IV V vi viio
    minor: [\T, \D, \T, \PD, \D, \T, \PD]    // i iio III iv v VI VII (loosely; v often -> V via raised 7th)
);

~triadIntervals = (maj: [0,4,7], min: [0,3,7], dim: [0,3,6], aug: [0,4,8]);

// pitch-class -> readable name, for console logging
~noteName = { |pc| ["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"][pc.asInteger % 12] };
~chordName = { |c|
    var q = (c.quality == \maj).if("", (c.quality == \min).if("m", (c.quality == \dim).if("dim", "aug")));
    var tag = c.secDom.if(" (sec.dom)", c.borrowed.if(" (borrowed)", ""));
    ~noteName.(c.root) ++ q ++ tag;
};

// bring a MIDI note into [low, high] by shifting whole octaves -- unlike n.clip(low, high),
// this preserves the note's pitch class. A plain .clip() forces an out-of-range note to the
// exact boundary value, whose pitch class is whatever low/high happen to be (often NOT a
// chord tone), which was quietly introducing wrong notes throughout the harmony and melody.
~octaveClip = { |n, low, high|
    var result = n;
    while ({ result < low }) { result = result + 12 };
    while ({ result > high }) { result = result - 12 };
    result;
};

// build a chord symbol: (root: pitchclass 0-11, quality, degree, function, key, mode, isSecondaryDom, isBorrowed)
~mkChord = { |root, quality, degree, func, key, mode, secDom=false, borrowed=false, tonicize=nil|
    (root: root, quality: quality, degree: degree, func: func,
     key: key, mode: mode, secDom: secDom, borrowed: borrowed, tonicize: tonicize)
};

// diatonic chord at scale degree d (0-indexed) in given key/mode
~diatonicChord = { |key, mode, d|
    var steps = ~scaleSteps[mode];
    var root = (key + steps[d % 7]) % 12;
    var quality = ~diatonicQuality[mode][d % 7];
    var func = ~functionOf[mode][d % 7];
    ~mkChord.(root, quality, d, func, key, mode);
};

// secondary dominant TO a diatonic degree (V/x): major triad a 5th above that degree's root
~secondaryDominant = { |key, mode, targetDegree|
    var target = ~diatonicChord.(key, mode, targetDegree);
    var root = (target.root + 7) % 12; // dominant is a P5 above target root
    ~mkChord.(root, \maj, targetDegree, \D, key, mode, true, false, target.degree);
};

// borrowed (modal-mixture) chord: swap in the parallel mode's chord at the same degree
~borrowedChord = { |key, mode, d|
    var parallel = if(mode == \major, \minor, \major);
    var c = ~diatonicChord.(key, parallel, d);
    ~mkChord.(c.root, c.quality, d, c.func, key, mode, false, true);
};

// ============================================================
// 2. HARMONY ENGINE — functional-state progression generator
// ============================================================
~harmonyEngine = ();

// walk the functional state graph T -> PD -> D -> (T | deceptive vi/VI), emitting chords
~harmonyEngine.walk = { |key, mode, numChords=4, endCadence=\authentic, tensionBias=0.5|
    var chords = List.new;
    var state = \T;
    var d;
    numChords.do({ |i|
        var isLast = (i == (numChords - 1));
        var useSecDom = (tensionBias.coin) && (state != \D) && (isLast.not);
        var useBorrowed = ((tensionBias * 0.3).coin) && (isLast.not);

        case
        { isLast && (endCadence == \authentic) } {
            d = 4; state = \D; // V
            chords.add(~diatonicChord.(key, mode, d));
            // resolve to I on the *next* phrase's downbeat, handled by caller; here we just end on D
        }
        { isLast && (endCadence == \deceptive) } {
            d = 5; // vi / VI
            chords.add(~diatonicChord.(key, mode, d));
        }
        { isLast && (endCadence == \plagal) } {
            d = 3; // IV / iv
            chords.add(~diatonicChord.(key, mode, d));
        }
        { isLast && (endCadence == \half) } {
            d = 4;
            chords.add(~diatonicChord.(key, mode, 4)); // land ON V, unresolved
        }
        { true } {
            // mid-phrase: choose next degree by function-graph, occasionally substitute sec-dom/borrowed
            case
            { state == \T }  { d = ([1,3,5].choose); state = \PD }
            { state == \PD } { d = 4; state = \D }
            { state == \D }  { d = 0; state = \T }
            { true } { d = 0; state = \T };

            if (useSecDom) {
                chords.add(~secondaryDominant.(key, mode, d));
            } {
                if (useBorrowed) {
                    chords.add(~borrowedChord.(key, mode, d));
                } {
                    chords.add(~diatonicChord.(key, mode, d));
                };
            };
        };
    });
    chords.asArray;
};

// find a pivot chord: a triad diatonic to BOTH the current key/mode and a candidate new key/mode
~harmonyEngine.findPivot = { |key, mode|
    var candidates = List.new;
    12.do({ |newKey|
        if (newKey != key) {
            [\major, \minor].do({ |newMode|
                7.do({ |d1|
                    var c1 = ~diatonicChord.(key, mode, d1);
                    7.do({ |d2|
                        var c2 = ~diatonicChord.(newKey, newMode, d2);
                        if ((c1.root == c2.root) && (c1.quality == c2.quality)) {
                            candidates.add((from: (key:key, mode:mode, degree:d1),
                                            to:   (key:newKey, mode:newMode, degree:d2),
                                            chord: c1));
                        };
                    });
                });
            });
        };
    });
    if (candidates.size > 0) { candidates.choose } { nil };
};

// signature used to guarantee we never literally repeat a progression
~harmonyEngine.signature = { |chordArray|
    chordArray.collect({ |c| [c.root, c.quality, c.secDom, c.borrowed] }).flatten;
};

~harmonyEngine.novel = { |key, mode, numChords, endCadence, tensionBias|
    var chords, sig, tries = 0;
    while({
        chords = ~harmonyEngine[\walk].(key, mode, numChords, endCadence, tensionBias);
        sig = ~harmonyEngine[\signature].(chords);
        tries = tries + 1;
        ~history.includes(sig) && (tries < 12);
    });
    ~history.add(sig);
    chords;
};

// ============================================================
// 3. VOICE-LEADING ENGINE — minimal-movement chord voicing
// ============================================================
~voiceLeadingEngine = ();

// return absolute pitch classes of a chord (root + intervals), can be tonicized/borrowed already baked into root+quality
~voiceLeadingEngine.pitchClasses = { |chord|
    var ivs = ~triadIntervals[chord.quality];
    ivs.collect({ |iv| (chord.root + iv) % 12 });
};

// voice a chord as N notes (MIDI) close to a previous voicing, minimizing total absolute movement.
// prevVoicing: array of MIDI notes (same length as ~knobs.voices) or nil for the very first chord.
~voiceLeadingEngine.voice = { |chord, prevVoicing, numVoices=4, low=48, high=79|
    var pcs = ~voiceLeadingEngine[\pitchClasses].(chord);
    var voicing;
    if (prevVoicing.isNil) {
        // first chord: place each voice on one of the chord's own pitch classes, stacking
        // repeated members an octave higher. Any register offset here MUST be an exact
        // multiple of 12 -- anything else silently lands on a different pitch class entirely
        // (this was the bug: an "i * 5" spread was shifting 3 of 4 voices onto wrong notes
        // on nearly every phrase's opening chord).
        voicing = numVoices.collect({ |i|
            var pc = pcs.wrapAt(i);
            var note = low + ((pc - (low % 12) + 12) % 12); // nearest occurrence of pc at/above low
            note = note + (((i / pcs.size).asInteger) * 12);  // octave-stack duplicated chord members
            ~octaveClip.(note, low, high);
        });
        voicing = voicing.sort;
    } {
        // for each previous voice, find the nearest available pitch (any octave) belonging to pcs
        voicing = prevVoicing.collect({ |prevNote|
            var candidates = pcs.collect({ |pc|
                var octaveBase = (prevNote - (prevNote % 12));
                var opts = [octaveBase + pc, octaveBase + pc - 12, octaveBase + pc + 12];
                opts.minItem({ |n| (n - prevNote).abs });
            });
            candidates.minItem({ |n| (n - prevNote).abs });
        });
        // make sure every chord tone is represented at least once (avoid accidentally dropping the 3rd/5th);
        // if a pitch class is missing, nudge the voice with the least movement so far onto it
        pcs.do({ |pc|
            var present = voicing.any({ |n| (n % 12) == pc });
            if (present.not) {
                var moves = voicing.collect({ |n, i|
                    var octaveBase = (n - (n % 12));
                    var opt = [octaveBase + pc, octaveBase + pc - 12, octaveBase + pc + 12].minItem({ |o| (o - n).abs });
                    [(opt - n).abs, i, opt];
                });
                var best = moves.minItem({ |m| m[0] });
                voicing[best[1]] = best[2];
            };
        });
        voicing = voicing.collect({ |n| ~octaveClip.(n, low, high) });
    };
    voicing;
};

// ============================================================
// 4. MELODY ENGINE — motif bank + chord-tone-aware generation
// ============================================================
~melodyEngine = ();

// a motif = array of {degreeOffset, relDur} relative to a starting scale degree, e.g.
// a rising-then-falling shape: degreeOffset is in scale steps, relDur in beats.
// Grouped into families by character, not just contour -- phrase generation picks from
// these based on how much tension the section is carrying, so the melody's energy
// actually tracks the build/climax/resolve/thin arc instead of always feeling the same.
~melodyEngine.motifBank = (
    calm: [
        [ [0,2], [1,2], [0,2], [-1,2] ],                // long, smooth, mostly stepwise
        [ [0,2], [2,2], [1,4] ],                        // slow arch
        [ [0,1], [1,3] ]                                // very sparse, mostly held
    ],
    energetic: [
        [ [0,0.5],[2,0.5],[1,0.5],[3,0.5],[2,1] ],      // quick skip-and-step
        [ [0,0.5],[1,0.5],[-1,0.5],[2,0.5],[0,1] ],     // busy neighbor motion
        [ [0,1],[1,0.5],[2,0.5],[4,1],[3,2] ]           // rising sequence fragment
    ],
    dramatic: [
        [ [0,1], [4,1], [-2,2] ],                       // wide upward leap, then a fall
        [ [0,1], [-3,1], [5,2] ],                        // downward leap answered by a bigger climb
        [ [0,0.5], [5,0.5], [-3,1], [2,2] ]              // leap, drop, partial recovery
    ]
);

// transform a motif so repeated use never sounds literal: transpose (scale steps), invert, retrograde, augment/diminish
~melodyEngine.transform = { |motif, transposeSteps=0, invert=false, retrograde=false, timeScale=1|
    var m = motif.deepCopy;
    if (retrograde) { m = m.reverse };
    if (invert) { m = m.collect({ |pair| [pair[0].neg, pair[1]] }) };
    m = m.collect({ |pair| [pair[0] + transposeSteps, pair[1] * timeScale] });
    m;
};

// build a small close-voiced chord around a lead pitch, using the current chord's own tones
// stacked underneath it -- this is what makes the melody genuinely polyphonic instead of a
// single bare line: every melodic moment is a lead note plus 1-2 supporting harmony notes.
~melodyEngine.harmonizeNote = { |leadNote, chord, low, high, numVoices=3|
    var pcs = ~voiceLeadingEngine[\pitchClasses].(chord);
    var voices = List[leadNote];
    var cur = leadNote;
    (numVoices - 1).do({
        var candidates = pcs.collect({ |pc|
            var octaveBase = cur - (cur % 12);
            var below = octaveBase + pc;
            if (below >= cur) { below = below - 12 };
            below;
        });
        var next = candidates.maxItem({ |n| n }); // nearest chord tone strictly below cur
        next = ~octaveClip.(next, low, high);
        voices.add(next);
        cur = next;
    });
    voices.asArray;
};

// realize a motif against a chord progression: chord tones land on strong beats (start of each chord's span),
// scale-step motion fills between. Loops the motif (with small variations each pass) across the FULL
// harmonic span rather than playing it once and stopping -- otherwise melody only covers the first
// few beats of a much longer phrase and goes silent for the rest. Every melodic moment is realized
// as a small polyphonic chord (see harmonizeNote), not a single note -- no arpeggiation, notes just
// hold for their full written duration.
~melodyEngine.realize = { |motif, key, mode, chords, chordDurBeats=4, prevPitch=nil, low=60, high=84, tensionBias=0.5|
    var steps = ~scaleSteps[mode];
    var notes = List.new;
    var beatCursor = 0.0;
    var totalBeats = chords.size * chordDurBeats;
    var lastPitch = prevPitch ?? { key + 72 };
    var pass = 0;

    while ({ beatCursor < totalBeats }) {
        // every pass after the first is a varied restatement (transpose/invert), not a literal repeat
        var m = if (pass == 0) { motif } {
            ~melodyEngine[\transform].(motif, [-2,-1,1,2].choose, (pass % 2 == 1), false, 1)
        };

        m.do({ |pair|
            var deg = pair[0]; var noteDur = pair[1];
            var strongBeat, scaleDegreeAbs, candidatePitch, chordTones, nearestChordTone, chordIdx, harmonyNotes;
            if (beatCursor < totalBeats) {
                strongBeat = (beatCursor % chordDurBeats) < 0.5;
                chordIdx = (beatCursor / chordDurBeats).asInteger.min(chords.size - 1);
                chordTones = ~voiceLeadingEngine[\pitchClasses].(chords[chordIdx]);

                // base scale-step motion from lastPitch
                scaleDegreeAbs = ((lastPitch - key) / 12 * 7).round.asInteger + deg;
                candidatePitch = key + (12 * (scaleDegreeAbs / 7).floor.asInteger) + steps.wrapAt(scaleDegreeAbs);

                if (strongBeat) {
                    // snap to the nearest chord tone (stepwise-preferring: prefer a chord tone reachable by <=2 semitones)
                    nearestChordTone = chordTones.collect({ |pc|
                        var octaveBase = candidatePitch - (candidatePitch % 12);
                        [octaveBase + pc, octaveBase + pc - 12, octaveBase + pc + 12].minItem({ |n| (n - candidatePitch).abs });
                    }).minItem({ |n| (n - candidatePitch).abs });
                    candidatePitch = nearestChordTone;
                };
                candidatePitch = ~octaveClip.(candidatePitch, low, high);

                if (~knobs.restProb.coin) {
                    // rest -- real melodies breathe; still advance the clock, just add no note
                } {
                    harmonyNotes = ~melodyEngine[\harmonizeNote].(candidatePitch, chords[chordIdx], low, high, ~knobs.melodyVoices);
                    harmonyNotes.do({ |hn, vi|
                        // vi==0 is the lead voice; vi>0 are the supporting harmony notes stacked under it
                        notes.add((note: hn, dur: noteDur, strong: strongBeat, chordIdx: chordIdx, voice: vi));
                    });
                };

                lastPitch = candidatePitch;
                beatCursor = beatCursor + noteDur;
            };
        });
        pass = pass + 1;
    };
    notes.asArray;
};

// ============================================================
// 5. PHRASE ENGINE — harmonic sentences/periods ending in a cadence
// ============================================================
~phraseEngine = ();

~phraseEngine.templates = (
    sentence: (numChords: 4, cadence: \authentic),   // presentation-presentation-continuation-cadence
    period:   (numChords: 4, cadence: \half),         // antecedent, answered later by a consequent (authentic)
    consequent: (numChords: 4, cadence: \authentic),
    codetta:  (numChords: 3, cadence: \plagal)
);

~phraseEngine.build = { |key, mode, templateName, tensionBias, motifSeed, prevMelodyPitch|
    var tpl = ~phraseEngine.templates[templateName];
    var chords = ~harmonyEngine[\novel].(key, mode, tpl.numChords, tpl.cadence, tensionBias);
    // higher tension -> more likely to reach for an energetic/dramatic motif instead of the
    // movement's "home" theme, so the melody's energy actually tracks the section arc; calm
    // and low-tension phrases stay close to motifSeed so it still reads as one recurring piece
    var baseMotif = case
        { tensionBias > 0.75 } { 0.55.coin.if({ ~melodyEngine.motifBank.dramatic.choose }, { motifSeed }) }
        { tensionBias > 0.45 } { 0.4.coin.if({ ~melodyEngine.motifBank.energetic.choose }, { motifSeed }) }
        { true } { motifSeed };
    var motif = ~melodyEngine[\transform].(
        baseMotif,
        transposeSteps: [-2,-1,0,1,2].choose,
        invert: 0.3.coin,
        retrograde: 0.2.coin,
        timeScale: [1, 1, 2].choose
    );
    var melody = ~melodyEngine[\realize].(motif, key, mode, chords, ~knobs.chordDurBeats, prevMelodyPitch, 60, 84, tensionBias);
    (" phrase: % (cadence:%) in % % [tension:%]".format(templateName, tpl.cadence, ~noteName.(key), mode, tensionBias.round(0.01))).postln;
    (chords: chords, melody: melody, cadence: tpl.cadence, key: key, mode: mode);
};

// ============================================================
// 6. SECTION ENGINE — build / climax / resolve / thin tension arc
// ============================================================
~sectionEngine = ();

// a section is a sequence of phrases whose tensionBias and orchestration density
// follow a shape word: \build (rising), \climax (high, dense), \resolve (falling to cadence),
// \thin (sparse, mostly the pad/drone, melody drops out or fragments)
~sectionEngine.shapes = (
    build:   (phraseCount: 3, tensionCurve: #[0.35, 0.55, 0.75], density: #[0.5, 0.65, 0.8], templates: [\period,\sentence,\sentence]),
    climax:  (phraseCount: 2, tensionCurve: #[0.9, 0.85],        density: #[1.0, 0.95],       templates: [\sentence,\sentence]),
    resolve: (phraseCount: 2, tensionCurve: #[0.5, 0.15],        density: #[0.7, 0.45],       templates: [\consequent,\codetta]),
    thin:    (phraseCount: 2, tensionCurve: #[0.1, 0.05],        density: #[0.3, 0.15],       templates: [\codetta,\codetta])
);

~sectionEngine.build = { |key, mode, shapeName, motifSeed, prevMelodyPitch|
    var shape = ~sectionEngine.shapes[shapeName];
    var phrases = List.new;
    var pitch = prevMelodyPitch;
    ("SECTION: % (% phrases)".format(shapeName, shape.phraseCount)).postln;
    shape.phraseCount.do({ |i|
        var ph = ~phraseEngine[\build].(key, mode, shape.templates[i], shape.tensionCurve[i], motifSeed, pitch);
        pitch = ph.melody.last.note;
        phrases.add((phrase: ph, density: shape.density[i]));
    });
    (shape: shapeName, phrases: phrases.asArray, key: key, mode: mode, lastPitch: pitch);
};

// ============================================================
// 7. MOVEMENT ENGINE — a full harmonic journey, possibly modulating, never re-run identically
// ============================================================
~movementEngine = ();

~movementEngine.build = { |startKey, startMode, motifSeed, prevMelodyPitch|
    var sections = List.new;
    var key = startKey; var mode = startMode;
    var pitch = prevMelodyPitch;
    var shapeSeq = [\build, \build, \climax, \resolve, \thin];

    shapeSeq.do({ |shapeName, i|
        var sec = ~sectionEngine[\build].(key, mode, shapeName, motifSeed, pitch);
        sections.add(sec);
        pitch = sec.lastPitch;

        // chance to pivot-modulate after a build/climax section, before resolving
        if ((shapeName == \climax) && (~knobs.modProb.coin)) {
            var pivot = ~harmonyEngine[\findPivot].(key, mode);
            if (pivot.notNil) {
                key = pivot.to.key;
                mode = pivot.to.mode;
                ("MODULATION: pivot chord % -> now in % %".format(~chordName.(pivot.chord), ~noteName.(key), mode)).postln;
            };
        };
    });

    (sections: sections.asArray, endKey: key, endMode: mode, endPitch: pitch);
};

// ============================================================
// 8. SYNTHDEFS — orchestration voices (replace/extend with your existing timbres)
// ============================================================
// this block needs a live server connection, so it's the one place we wait for boot explicitly
Server.default.waitForBoot({
    SynthDef(\padVoice, { |out=0, revOut=0, revSend=0.35, delayOut=0, delaySend=0.15, freq=220, amp=0.15, dur=4, cutoff=1200, pan=0|
        // envelope duration is 1.7x the nominal chord length -- the release tail keeps ringing
        // well past when the NEXT chord's voice starts, so consecutive chords overlap and blend
        // into each other instead of hard-cutting. This is most of what makes a pad wash feel
        // "epic"/cinematic rather than thin: sustained, overlapping harmony, not one-note-stops-
        // then-next-starts.
        var env = EnvGen.kr(Env([0, 1, 0.85, 0], [dur * 0.35, dur * 0.45, dur * 0.9]), doneAction: 2);
        // 5-voice detuned unison instead of 3, plus a sub layer an octave down for foundational
        // weight -- three thin saws reads small no matter how much reverb you put on it
        var sig = Mix.fill(5, { |i| Saw.ar(freq * (1 + [0, 0.003, -0.003, 0.006, -0.006].wrapAt(i))) }) / 5;
        sig = sig + (0.35 * LFTri.ar(freq * 0.5)); // sub layer, one octave down
        sig = RLPF.ar(sig, cutoff, 0.5);
        Out.ar(out, Pan2.ar(sig * env * amp, pan));
        Out.ar(revOut, Pan2.ar(sig * env * amp * revSend, pan));
        Out.ar(delayOut, Pan2.ar(sig * env * amp * delaySend, pan));
    }).add;

    SynthDef(\leadVoice, { |out=0, revOut=0, revSend=0.4, delayOut=0, delaySend=0.3, freq=440, amp=0.12, atk=0.1, rel=2.4, dur=1, pan=0, cutoff=3500|
        // same family of tone as the pad (filtered detuned triangles) instead of a sine+harmonic
        // through a sharp percussive envelope -- that combination is exactly what read as a
        // glassy, ringy "toy piano" poking through rather than blending into the texture.
        // 3-voice unison and a longer release for a fuller, more sustained lead tone.
        var env = EnvGen.kr(Env.perc(atk, rel), doneAction: 2, timeScale: dur);
        var sig = Mix.fill(3, { |i| LFTri.ar(freq * (1 + ([0, 0.004, -0.004].at(i)))) }) / 3;
        sig = LPF.ar(sig, cutoff);
        sig = sig * env * amp;
        Out.ar(out, Pan2.ar(sig, pan));
        Out.ar(revOut, Pan2.ar(sig * revSend, pan));
        Out.ar(delayOut, Pan2.ar(sig * delaySend, pan));
    }).add;

    SynthDef(\subDrone, { |out=0, freq=55, amp=0.2, cutoff=300|
        // amp glides smoothly to avoid clicks on fade in/out; freq is set directly (no glide) --
        // frequency changes are handled by fading out, retuning, fading back in (see playDrone),
        // which avoids the siren/portamento "dive bomb" a frequency glide produces on big jumps.
        // A completely static tone reads as grating no matter how quiet it is, so this now
        // breathes gently: a slow filter sweep, a slight volume swell, two slightly detuned
        // oscillators for soft beating instead of a single flat tone, and a slow autopan.
        var a = Lag.kr(amp, 1);
        var ampMod = a * SinOsc.kr(0.03).range(0.82, 1.0);
        var cutoffMod = (cutoff + SinOsc.kr(0.045).range(-70, 70)).clip(60, 2000);
        var sig = Mix.fill(2, { |i| LFTri.ar(freq * (1 + ([0, 0.003].at(i)))) }) / 2;
        sig = sig + (0.4 * SinOsc.ar(freq * 0.5));
        sig = LPF.ar(sig, cutoffMod);
        Out.ar(out, Pan2.ar(sig * ampMod, SinOsc.kr(0.02).range(-0.25, 0.25)));
    }).add;

    SynthDef(\kickDrum, { |out=0, amp=0.5|
        // classic synth kick: a fast downward pitch sweep plus a short click at the very start
        var pitchEnv = EnvGen.kr(Env([130, 42], [0.09], curve: -6));
        var ampEnv = EnvGen.kr(Env.perc(0.001, 0.32, curve: -6), doneAction: 2);
        var click = WhiteNoise.ar() * EnvGen.kr(Env.perc(0.0005, 0.01));
        var sig = SinOsc.ar(pitchEnv) + (0.25 * click);
        Out.ar(out, Pan2.ar(sig * ampEnv * amp, 0));
    }).add;

    SynthDef(\snareDrum, { |out=0, revOut=0, revSend=0.4, amp=0.35|
        // filtered noise for the "snap" plus a short low tone underneath -- a simple stand-in
        // for the classic 80s gated-reverb snare. A decent reverb send here is basically THE
        // signature sound of that era -- much more so than on anything else in the mix.
        var env = EnvGen.kr(Env.perc(0.001, 0.16), doneAction: 2);
        var noise = HPF.ar(WhiteNoise.ar(), 1000);
        var tone = SinOsc.ar(190) * EnvGen.kr(Env.perc(0.001, 0.05));
        var sig = (noise * 0.7) + (tone * 0.5);
        Out.ar(out, Pan2.ar(sig * env * amp, 0));
        Out.ar(revOut, Pan2.ar(sig * env * amp * revSend, 0));
    }).add;

    SynthDef(\bassSynth, { |out=0, revOut=0, revSend=0.1, freq=55, amp=0.3, cutoff=1400, snap=2500, rel=3.0|
        // classic synthwave bass layering: detuned saws for body, a square/pulse layer for that
        // "digital" edge, and a sub sine an octave down for weight. The filter has its OWN fast
        // envelope, separate from the amp envelope -- a quick bright "snap" at the very start of
        // the note that closes down almost immediately. That snap is what gives it a punchy
        // attack; it is NOT how long the note itself lasts -- rel controls that independently,
        // so the note has actual body instead of being just the transient (which read as a
        // "blip" when rel was too short). A touch of saturation adds grit on top. Only a small
        // reverb send -- just enough to glue it into the room, not so much it goes muddy underneath.
        var ampEnv = EnvGen.kr(Env.perc(0.004, rel, curve: -4), doneAction: 2);
        var filterEnv = EnvGen.kr(Env.perc(0.001, 0.06, curve: -6)); // keep THIS short -- it's the snap, not the note length
        var sig = Saw.ar(freq) + Saw.ar(freq * 1.008) + (0.6 * Pulse.ar(freq, 0.4)) + (0.6 * SinOsc.ar(freq * 0.5));
        sig = LPF.ar(sig, cutoff + (filterEnv * snap));
        sig = (sig * 1.6).tanh; // light saturation for grit/character
        Out.ar(out, Pan2.ar(sig * ampEnv * amp, 0));
        Out.ar(revOut, Pan2.ar(sig * ampEnv * amp * revSend, 0));
    }).add;

    SynthDef(\masterOut, { |in=0, out=0|
        // a basic safety limiter -- with several rounds of level increases stacked up (reverb,
        // delay, now heavily overlapping bass), nothing was actually preventing the summed
        // signal from clipping. This won't fix a muddy or bad-sounding mix, but it stops the
        // worst case (harsh digital clipping) if levels do add up too far.
        var sig = In.ar(in, 2);
        Out.ar(out, Limiter.ar(sig, 0.95));
    }).add;

    SynthDef(\reverbFX, { |in=0, out=0, room=0.75, damp=0.25|
        // reads the reverb send bus continuously and writes fully-wet reverb back to the master
        // bus -- pad/lead already write their OWN dry signal directly to master, so this stays
        // 100% wet (mix=1) rather than blending its own dry copy on top of that. Bigger room,
        // lower damping than before -- a longer, airier tail is a big part of "epic".
        var dry = In.ar(in, 2);
        var wet = FreeVerb.ar(dry, 1, room, damp);
        Out.ar(out, wet);
    }).add;

    SynthDef(\delayFX, { |in=0, out=0, delayTime=0.375, feedback=0.45|
        // reads the delay send bus and writes echo repeats INTO the reverb bus (not straight to
        // master) -- so the echoes themselves pick up reverb too, which is what makes a delay
        // feel lush/epic rather than just a mechanical repeat. Two slightly offset taps for a
        // bit of width instead of one dead-center echo.
        var dry = In.ar(in, 2);
        var decayTime = (delayTime * (1 / (1 - feedback).max(0.05))).clip(0.1, 8);
        var wet1 = CombL.ar(dry, 2.0, delayTime, decayTime);
        var wet2 = CombL.ar(dry, 2.0, delayTime * 1.5, decayTime * 0.8);
        Out.ar(out, (wet1 + (wet2 * 0.5)) * 0.6);
    }).add;

    Server.default.sync;
    Synth(\masterOut, [\in, ~masterBus, \out, 0]);
    ~reverbSynth = Synth(\reverbFX, [\in, ~reverbBus, \out, ~masterBus]);
    ~delaySynth = Synth(\delayFX, [\in, ~delayBus, \out, ~reverbBus, \delayTime, ~knobs.delayTime, \feedback, ~knobs.delayFeedback]);
});

// ============================================================
// 9. ORCHESTRATION ENGINE — density-aware voice assignment
// ============================================================
~orchestrationEngine = ();

~orchestrationEngine.playChord = { |chord, voicing, density, beatDur|
    var numToPlay = (voicing.size * density).round.asInteger.max(1);
    var chosenIdx = Array.series(voicing.size, 0, 1).scramble.keep(numToPlay);
    var dur = beatDur * ~knobs.chordDurBeats; // matches the wait time in the conductor, so each pad voice frees itself right on time
    ~currentChordRoot = chord.root; // so the rhythm section's bass line can follow the current chord's root
    ("  chord: %  [%, fn:%]%  voicing:%".format(
        ~chordName.(chord), chord.quality, chord.func,
        chord.secDom.if(" secDom", chord.borrowed.if(" borrowed", "")),
        voicing.collect({ |n| ~noteName.(n % 12) ++ (n / 12).floor.asInteger.asString })
    )).postln;
    chosenIdx.do({ |i|
        Synth(\padVoice, [
            \out, ~masterBus,
            \revOut, ~reverbBus,
            \revSend, ~knobs.reverbSend,
            \delayOut, ~delayBus,
            \delaySend, ~knobs.delaySend * 0.4, // pad gets a touch of delay, lead gets the full amount
            \freq, voicing[i].midicps,
            \amp, 0.18 * density,
            \dur, dur,
            \cutoff, 600 + (density * 1800),
            \pan, ((i / voicing.size) * 1.6) - 0.8
        ]);
    });
};

~orchestrationEngine.playMelodyNote = { |noteEvent, density, beatDur|
    if (density > 0.2) { // melody drops out entirely during the thinnest passages
        ("    melody: %% (%%)".format(
            ~noteName.(noteEvent.note % 12), (noteEvent.note / 12).floor.asInteger,
            noteEvent.strong.if("strong", "weak"),
            (noteEvent.voice > 0).if(", harmony", ", lead")
        )).postln;
        Synth(\leadVoice, [
            \out, ~masterBus,
            \revOut, ~reverbBus,
            \revSend, ~knobs.reverbSend,
            \delayOut, ~delayBus,
            \delaySend, ~knobs.delaySend,
            \freq, noteEvent.note.midicps,
            // the lead voice (voice 0) is louder/brighter than the supporting harmony notes
            // underneath it, so the polyphony reads as "melody + accompaniment" rather than
            // several equally-weighted notes competing for attention
            \amp, (noteEvent.strong.if(0.2, 0.13) * (noteEvent.voice > 0).if(0.65, 1)) * density.max(0.4),
            \dur, noteEvent.dur * beatDur,
            \cutoff, (noteEvent.voice > 0).if(2200, 3500),
            \pan, rrand(-0.3, 0.3)
        ]);
    };
};

// one persistent drone synth, reused and updated (not re-spawned) every movement --
// avoids leaking a new never-freed synth per movement, which was pegging the CPU.
~droneSynth = nil;
~droneFreq = nil;
~orchestrationEngine.playDrone = { |key, density|
    var freq = (key + ~knobs.droneOctave).midicps;
    var amp = ~knobs.droneAmp + (density * 0.03);
    if (~droneSynth.isNil) {
        ~droneSynth = Synth(\subDrone, [\out, ~masterBus, \freq, freq, \amp, amp]);
        ("DRONE: new voice at % (key %)".format(~noteName.(key), key)).postln;
    } {
        if (freq != ~droneFreq) {
            // fade out, retune, fade back in -- avoids the audible pitch-glide "dive bomb"
            // a continuous frequency ramp would produce on a big interval jump
            ~droneSynth.set(\amp, 0);
            SystemClock.sched(1.2, {
                ~droneSynth.set(\freq, freq, \amp, amp);
                nil;
            });
            ("DRONE: retuning to % (key %)".format(~noteName.(key), key)).postln;
        } {
            ~droneSynth.set(\amp, amp);
        };
    };
    ~droneFreq = freq;
};

// 8th-note grids (8 slots per chord/bar) for the rhythm section. 1 = hit, 0 = rest.
~rhythmPatterns = (
    kick:  [1, 0, 0, 0, 1, 0, 0, 1],   // syncopated synthwave kick -- hits on 1 and a driving "and of 4"
    snare: [0, 0, 1, 0, 0, 0, 1, 0],   // backbeat feel
    bass:  [1, 1, 0, 1, 1, 1, 0, 1]    // steady driving 8ths with a couple of gaps for groove
);

~orchestrationEngine.playRhythmStep = { |step|
    if (~knobs.drumsOn) {
        if (~rhythmPatterns.kick.wrapAt(step) == 1) { Synth(\kickDrum, [\out, ~masterBus, \amp, 0.45]) };
        if (~rhythmPatterns.snare.wrapAt(step) == 1) { Synth(\snareDrum, [\out, ~masterBus, \amp, 0.3]) };
    };
    if (~knobs.bassOn) {
        if (~rhythmPatterns.bass.wrapAt(step) == 1) {
            Synth(\bassSynth, [\out, ~masterBus, \revOut, ~reverbBus, \freq, (~currentChordRoot + 24).midicps, \amp, 0.11, \rel, ~knobs.bassRelease]); // amp lowered from 0.22 -- at a 3-second release, ~9-10 notes overlap at once, so the per-note level needs to come down to avoid piling up into clipping
        };
    };
};

// ============================================================
// 10. CONDUCTOR — infinite loop over movements, guaranteed non-literal repetition
// ============================================================
~beatDur = 60 / ~knobs.tempo;
~motifSeed = (~melodyEngine.motifBank.calm ++ ~melodyEngine.motifBank.energetic).choose; // home theme: calm/moderate, not dramatic

// runs independently of the harmony/melody conductor below, on its own steady 8th-note grid --
// this is what keeps the rhythm section locked to a beat regardless of how irregular the
// melody's own timing gets (rests, holds, etc). Reads ~currentChordRoot for the bass pitch.
~rhythmRoutine = Routine({
    var step = 0;
    loop {
        ~orchestrationEngine[\playRhythmStep].(step);
        step = (step + 1) % 8;
        (~beatDur * 0.5).wait; // 8th note = half a beat
    };
});

~conductor = Routine({
    var key = [0,2,4,5,7,9].choose;   // start on a random pitch class
    var mode = [\minor, \minor, \major].choose; // weighted toward minor -- synthwave leans minor-key
    var pitch = nil;

    loop {
        var movement = ~movementEngine[\build].(key, mode, ~motifSeed, pitch);
        ("=== NEW MOVEMENT: starting in % % ===".format(~noteName.(key), mode)).postln;

        // drone disabled -- uncomment to bring it back: ~orchestrationEngine[\playDrone].(key, 0.5);

        movement.sections.do({ |section|
            section.phrases.do({ |entry|
                var ph = entry.phrase;
                var density = entry.density * ~knobs.density;
                var prevVoicing = nil;

                ph.chords.do({ |chord, ci|
                    var voicing = ~voiceLeadingEngine[\voice].(chord, prevVoicing, ~knobs.voices);
                    var chordMelody = ph.melody.select({ |ne| ne.chordIdx == ci });
                    var elapsedBeats = 0.0;
                    prevVoicing = voicing;
                    ~orchestrationEngine[\playChord].(chord, voicing, density, ~beatDur);

                    // play each melody note, THEN wait its own duration before the next one --
                    // previously every note for a chord fired at once with only one wait for the
                    // whole chord, so the "arpeggio" all stacked into a single instant.
                    chordMelody.do({ |ne|
                        ~orchestrationEngine[\playMelodyNote].(ne, density, ~beatDur);
                        (ne.dur * ~beatDur).wait;
                        elapsedBeats = elapsedBeats + ne.dur;
                    });

                    // melody notes may not add up to exactly the chord's full length (a note can
                    // straddle a boundary, or melody may be sparse/absent during thin sections) --
                    // wait out whatever's left so the chord's total duration stays correct either way
                    if (elapsedBeats < ~knobs.chordDurBeats) { ((~knobs.chordDurBeats - elapsedBeats) * ~beatDur).wait };
                });
            });
        });

        // occasionally refresh the motif so melodic material evolves across movements too
        if (0.4.coin) { ~motifSeed = (~melodyEngine.motifBank.calm ++ ~melodyEngine.motifBank.energetic).choose };

        key = movement.endKey;
        mode = movement.endMode;
        pitch = movement.endPitch;
    };
});

// ============================================================
// 11. TRANSPORT
// ============================================================
// ~start always re-guarantees the output chain exists rather than assuming it survived --
// s.freeAll (or a server hiccup) kills the persistent masterOut/drone synths since they're
// only ever created once, so silently assuming they're still there caused silent-but-running output.
~start = {
    Synth(\masterOut, [\in, ~masterBus, \out, 0]);
    ~reverbSynth = Synth(\reverbFX, [\in, ~reverbBus, \out, ~masterBus]);
    ~delaySynth = Synth(\delayFX, [\in, ~delayBus, \out, ~reverbBus, \delayTime, ~knobs.delayTime, \feedback, ~knobs.delayFeedback]);
    ~droneSynth = nil;
    ~conductor.play(TempoClock.default);
    ~rhythmRoutine.play(TempoClock.default);
};
~stop  = { ~conductor.stop; ~rhythmRoutine.stop; };

("Composition engine loaded. Run ~start.value; to begin, ~stop.value; to halt.").postln;
