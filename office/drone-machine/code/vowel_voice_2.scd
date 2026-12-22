/*
================================================================================
VOWEL VOICE -- a standalone, isolated experiment. Not connected to the
composition engine. One voice, one technique, mastered on its own first.
--------------------------------------------------------------------------------
TECHNIQUE: source-filter (subtractive) formant synthesis -- the same principle
as a talk-box, or the human vocal tract itself. A harmonically-rich excitation
source (here: a sawtooth, which has energy at every harmonic) gets passed
through a bank of resonant bandpass filters. Each filter is tuned to one of
the vowel's "formants" -- the resonant frequencies the vocal tract naturally
emphasizes for that vowel shape. Summing several formant-filtered copies of
the same source produces the vowel's characteristic timbre.

DATA: the formant frequency/amplitude/bandwidth values below are NOT made up --
they're the classic Csound formant table (Piché & Nix, 1994), for a bass-range
voice. This is the exact same dataset the actively-maintained SuperCollider
"Vowel" quark uses internally (github.com/supercollider-quarks/Vowel). If you
ever want the quark instead of hand-rolling this yourself: Quarks.install("Vowel").

Run: boot the server (s.boot;), then select-all + evaluate this whole file.
Then try the individual test lines at the bottom ONE AT A TIME.
================================================================================
*/

s.boot;

(
// bass-voice formant data: 5 formants each (frequency Hz, amplitude dB, bandwidth Hz).
// Source: Csound formant table (Piché & Nix). Only 5 vowels to start -- add more
// (tenor/alto/soprano registers, or other languages' vowels) once these feel right.
~vowelFormants = (
    a: (freq: [600, 1040, 2250, 2450, 2750], amp: [0, -7,  -9,  -9,  -20], bw: [60, 70, 110, 120, 130]),
    e: (freq: [400, 1620, 2400, 2800, 3100], amp: [0, -12, -9,  -12, -18], bw: [40, 80, 100, 120, 120]),
    i: (freq: [250, 1750, 2600, 3050, 3340], amp: [0, -30, -16, -22, -28], bw: [60, 90, 100, 120, 120]),
    o: (freq: [400, 750,  2400, 2600, 2900], amp: [0, -11, -21, -20, -40], bw: [40, 80, 100, 120, 120]),
    u: (freq: [350, 600,  2400, 2675, 2950], amp: [0, -20, -32, -28, -36], bw: [40, 80, 100, 120, 120])
);

SynthDef(\vowelVoice, { |out=0, freq=110, amp=0.3, gate=1,
    // vowel A (the "from" vowel) -- 5 formants: freq, amplitude (dB), bandwidth (Hz)
    f1a=600, f2a=1040, f3a=2250, f4a=2450, f5a=2750,
    a1a=0,   a2a=(-7),  a3a=(-9),  a4a=(-9),  a5a=(-20),
    w1a=60,  w2a=70,    w3a=110,   w4a=120,   w5a=130,
    // vowel B (the "to" vowel) -- same shape. morph=0 -> pure A, morph=1 -> pure B
    f1b=600, f2b=1040, f3b=2250, f4b=2450, f5b=2750,
    a1b=0,   a2b=(-7),  a3b=(-9),  a4b=(-9),  a5b=(-20),
    w1b=60,  w2b=70,    w3b=110,   w4b=120,   w5b=130,
    morph=0,
    // realism controls -- what a bare saw+filter doesn't have that a real voice does
    bwScale=1.4,     // widens the formant resonances beyond the raw table values -- the idealized
                      // numbers, run through simple 2nd-order filters, ring more mechanically than
                      // a real vocal tract; wider = smoother/less "reedy", narrower = more nasal/piercing
    vibRate=5.5, vibDepth=0.006,  // subtle pitch vibrato -- a dead-static pitch is part of what
                                  // makes a formant tone read as an electronic reed instrument
    breath=0.04,      // a whisper of noise mixed into the source BEFORE filtering, so it gets
                       // colored by the same formants as the tone -- real voiced vowels are never
                       // 100% pure periodic signal, there's always a little turbulent air noise
    tilt=0.72|        // spectral tilt of the excitation source (0-1, lower = darker/rounder) --
                       // a raw sawtooth is brighter than an actual glottal pulse, which is a big
                       // part of what reads as "reedy" rather than vocal

    var srcRaw, src, env, freqsA, freqsB, ampsA, ampsB, bwsA, bwsB, freqs, amps, bws, bank, sig, vib;

    env = EnvGen.kr(Env.asr(0.05, 1, 0.4), gate, doneAction: 2);
    vib = 1 + (SinOsc.kr(vibRate) * vibDepth);

    // 3-voice detuned unison instead of one bare saw -- a perfectly pure single sawtooth has an
    // unnaturally regular harmonic series; a slight detune breaks that up and softens the buzz
    srcRaw = Mix.fill(3, { |i| Saw.ar(freq * vib * (1 + [0, 0.0025, -0.0025].at(i))) }) / 3;
    // roll off the top end to approximate a glottal pulse's natural spectral tilt (darker/rounder
    // than a raw saw), then blend in a touch of noise for breathiness -- both happen BEFORE the
    // formant bank so the filters shape the noise too, instead of it sitting on top as a separate hiss
    srcRaw = OnePole.ar(srcRaw, tilt); // stage 1
    srcRaw = OnePole.ar(srcRaw, tilt); // stage 2, chained onto stage 1's output -- genuine
                                        // two-stage cascade, steeper than a single pole alone
    src = srcRaw + (PinkNoise.ar() * breath);

    freqsA = [f1a, f2a, f3a, f4a, f5a]; freqsB = [f1b, f2b, f3b, f4b, f5b];
    ampsA  = [a1a, a2a, a3a, a4a, a5a]; ampsB  = [a1b, a2b, a3b, a4b, a5b];
    bwsA   = [w1a, w2a, w3a, w4a, w5a]; bwsB   = [w1b, w2b, w3b, w4b, w5b];

    // morph linearly interpolates every formant's frequency, amplitude, and bandwidth
    // between vowel A and vowel B -- THIS is the "vocal sweep": set morph from 0 to 1
    // (live, or ramped) and the filter bank glides smoothly from one vowel to the other
    freqs = freqsA + ((freqsB - freqsA) * morph);
    amps  = (ampsA + ((ampsB - ampsA) * morph)).dbamp;
    bws   = (bwsA + ((bwsB - bwsA) * morph)) * bwScale;

    bank = Mix.fill(5, { |i|
        // BPF's second argument is bandwidth/centerFreq (a ratio, not raw Hz) -- hence the divide
        BPF.ar(src, freqs[i], (bws[i] / freqs[i]).clip(0.001, 2)) * amps[i]
    });

    sig = bank * amp * env;
    Out.ar(out, Pan2.ar(sig, 0));
}).add;

// convenience: play a single static vowel by name, e.g. ~vowel.(\a, 110);
// returns the Synth so you can .set(\gate, 0) to release it, or .free it directly.
~vowel = { |vowelName, freq=110, amp=0.3|
    var v = ~vowelFormants[vowelName];
    Synth(\vowelVoice, [
        \freq, freq, \amp, amp,
        \f1a, v.freq[0], \f2a, v.freq[1], \f3a, v.freq[2], \f4a, v.freq[3], \f5a, v.freq[4],
        \a1a, v.amp[0],  \a2a, v.amp[1],  \a3a, v.amp[2],  \a4a, v.amp[3],  \a5a, v.amp[4],
        \w1a, v.bw[0],   \w2a, v.bw[1],   \w3a, v.bw[2],   \w4a, v.bw[3],   \w5a, v.bw[4],
        // vowel B defaults to the same as A (morph does nothing) unless you use ~vowelSweep instead
        \f1b, v.freq[0], \f2b, v.freq[1], \f3b, v.freq[2], \f4b, v.freq[3], \f5b, v.freq[4],
        \a1b, v.amp[0],  \a2b, v.amp[1],  \a3b, v.amp[2],  \a4b, v.amp[3],  \a5b, v.amp[4],
        \w1b, v.bw[0],   \w2b, v.bw[1],   \w3b, v.bw[2],   \w4b, v.bw[3],   \w5b, v.bw[4],
        \morph, 0
    ]);
};

// convenience: play a synth set up to sweep between two named vowels. Returns the Synth --
// animate the sweep yourself with s.set(\morph, x), from 0 (pure vowelA) to 1 (pure vowelB).
~vowelSweep = { |vowelAName, vowelBName, freq=110, amp=0.3|
    var va = ~vowelFormants[vowelAName];
    var vb = ~vowelFormants[vowelBName];
    Synth(\vowelVoice, [
        \freq, freq, \amp, amp,
        \f1a, va.freq[0], \f2a, va.freq[1], \f3a, va.freq[2], \f4a, va.freq[3], \f5a, va.freq[4],
        \a1a, va.amp[0],  \a2a, va.amp[1],  \a3a, va.amp[2],  \a4a, va.amp[3],  \a5a, va.amp[4],
        \w1a, va.bw[0],   \w2a, va.bw[1],   \w3a, va.bw[2],   \w4a, va.bw[3],   \w5a, va.bw[4],
        \f1b, vb.freq[0], \f2b, vb.freq[1], \f3b, vb.freq[2], \f4b, vb.freq[3], \f5b, vb.freq[4],
        \a1b, vb.amp[0],  \a2b, vb.amp[1],  \a3b, vb.amp[2],  \a4b, vb.amp[3],  \a5b, vb.amp[4],
        \w1b, vb.bw[0],   \w2b, vb.bw[1],   \w3b, vb.bw[2],   \w4b, vb.bw[3],   \w5b, vb.bw[4],
        \morph, 0
    ]);
};

("Vowel voice loaded. Try the test lines below, one at a time.").postln;
)

/*
--------------------------------------------------------------------------------
TEST LINES -- select and evaluate ONE AT A TIME (Shift+Enter / Ctrl+Enter on
just that line), don't run this whole block at once.
--------------------------------------------------------------------------------

// hold down a single vowel and listen to its character on its own
~a = ~vowel.(\a, 110);
~a.set(\gate, 0);  // release it when you're done listening

~i = ~vowel.(\i, 110);
~i.set(\gate, 0);

~u = ~vowel.(\u, 110);
~u.set(\gate, 0);

// a manual sweep: start on "a", then nudge morph toward "i" a bit at a time
~s = ~vowelSweep.(\a, \i, 110);
~s.set(\morph, 0.3);
~s.set(\morph, 0.6);
~s.set(\morph, 1.0);  // now it's fully "i"
~s.set(\gate, 0);

// a smooth, automatic sweep over a few seconds instead of manual steps
~s = ~vowelSweep.(\a, \u, 130);
~s.set(\morph, 0); // make sure it starts at vowel A
Routine({
    100.do({ |i|
        ~s.set(\morph, i / 99);
        0.03.wait;
    });
}).play;
// let that finish, then:
~s.set(\gate, 0);
*/
