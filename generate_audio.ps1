# generate_audio.ps1 - Pink Beat Dance 오디오 자산 생성기
# 해설 음성 6개 + 댄스 음악 6개 = 총 12개 WAV 파일 생성

$outDir = Join-Path $PSScriptRoot "mp3"
if (!(Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }

Write-Host "=== Pink Beat Dance 오디오 파일 생성 시작 ===" -ForegroundColor Magenta

# ─────────────────────────────────────────
# 1. 해설 음성 (TTS) 생성 - 한국어 Speech Synthesis
# ─────────────────────────────────────────
Add-Type -AssemblyName System.Speech

$commentaries = @(
    @{
        num = 1
        text = "첫 번째 섹션입니다. 제자리에서 가볍게 시작해 볼게요. 양발을 어깨 너비로 벌리고, 무릎을 살짝 구부려 주세요. 음악에 맞춰 고개를 좌우로 천천히 끄덕여 보세요. 어깨도 함께 살랑살랑 흔들어 줍니다. 긴장 풀고, 부드럽게, 자연스럽게 몸이 움직이도록 해주세요."
    }
    @{
        num = 2
        text = "두 번째 섹션입니다. 이번엔 팔 동작을 추가해 볼게요. 양팔을 옆으로 가볍게 들어 올리면서 어깨를 으쓱으쓱 해주세요. 오른쪽으로 한 번, 왼쪽으로 한 번, 번갈아가며 리듬을 타봅니다. 비트에 맞춰 팔을 흔들고, 자유롭게 표현해 보세요."
    }
    @{
        num = 3
        text = "세 번째 섹션입니다. 이제 상체 전체를 사용해 볼게요. 허리를 가볍게 틀면서 양팔을 크게 흔들어 보세요. 왼쪽 팔이 앞으로 올 때 오른발을 살짝 뒤로 빼주고, 오른팔이 앞으로 올 때는 왼발을 뒤로 빼주세요. 리듬에 몸을 맡기고, 더 크게 움직여 보세요."
    }
    @{
        num = 4
        text = "네 번째 섹션입니다. 이제 발 동작을 본격적으로 추가합니다. 오른발을 오른쪽으로 한 걸음 내딛으면서 양팔을 벌려주세요. 다시 제자리로 돌아오며 왼발도 같은 동작으로 반복합니다. 발끝으로 가볍게 뛰듯이 이동하면서 팔과 발이 함께 리듬을 타도록 해보세요."
    }
    @{
        num = 5
        text = "다섯 번째 섹션입니다. 동작이 더 커집니다. 양팔을 위로 높이 들어 올리면서 몸 전체를 오른쪽으로 기울여 보세요. 반대로 왼쪽으로도 기울이고, 이때 발도 함께 옮겨줍니다. 크게 흔들리는 파도처럼, 머리부터 발끝까지 온몸으로 비트를 느끼며 춤춰 보세요."
    }
    @{
        num = 6
        text = "마지막 여섯 번째 섹션입니다! 지금까지 배운 모든 동작을 합쳐서 온몸으로 표현해 보세요. 팔을 크게 벌리고, 발을 힘차게 딛고, 허리를 자유롭게 움직이며, 표정도 살려주세요. 이 순간을 즐기세요! 여러분은 이미 훌륭한 댄서입니다!"
    }
)

foreach ($item in $commentaries) {
    $outPath = Join-Path $outDir "commentary_$($item.num).wav"
    Write-Host "생성 중: commentary_$($item.num).wav" -ForegroundColor Cyan
    try {
        $synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
        $synth.Rate = -1   # slightly slower for clarity
        $synth.Volume = 90
        $synth.SetOutputToWaveFile($outPath)
        $synth.Speak($item.text)
        $synth.SetOutputToNull()
        $synth.Dispose()
        Write-Host "  완료!" -ForegroundColor Green
    } catch {
        Write-Host "  오류 발생: $_" -ForegroundColor Red
    }
}

# ─────────────────────────────────────────
# 2. 댄스 음악 (WAV 신스) 생성 - C# 인라인 컴파일
# ─────────────────────────────────────────
Write-Host "`n댄스 음악 생성 중..." -ForegroundColor Magenta

$csharp = @'
using System;
using System.IO;

public static class MusicGen {
    const int SR = 44100;
    const int DURATION = 60; // 60 seconds

    public static void Generate(string path, double bpm, int level) {
        int samples = SR * DURATION;
        float[] buf = new float[samples];
        double spb = 60.0 / bpm;      // seconds per beat
        double sp16 = spb / 4.0;      // seconds per 16th note

        Random rng = new Random(level * 7 + 13);

        // Scale/chord definitions per level
        double[] scaleFreqs = GetScale(level);
        double bassRoot = GetBassRoot(level);

        for (int i = 0; i < samples; i++) {
            double t = (double)i / SR;
            float v = 0f;

            // Kick drum (beats 1 & 3)
            double beatPos = (t % spb) / spb;
            double kickPhase = t % (spb * 2);
            if (kickPhase < spb * 0.22) {
                double kp = kickPhase / spb;
                double kFreq = 80.0 * Math.Exp(-kp * 14.0) + 40;
                double kEnv = Math.Exp(-kp * 18.0);
                v += (float)(Math.Sin(2 * Math.PI * kFreq * t) * kEnv * 0.55);
            }

            // Snare (beats 2 & 4)
            double snarePhase = (t + spb) % (spb * 2);
            if (level >= 1 && snarePhase < spb * 0.14) {
                double sp = snarePhase / spb;
                double sEnv = Math.Exp(-sp * 22.0);
                // noise approximation using sin sum
                double snare = Math.Sin(2*Math.PI*200*t*1.7) * 0.3
                             + Math.Sin(2*Math.PI*380*t*2.1) * 0.2
                             + Math.Sin(2*Math.PI*620*t*1.3) * 0.15;
                v += (float)(snare * sEnv * 0.35);
            }

            // Hi-hat (every 8th note from level 2, every 16th from level 4)
            if (level >= 2) {
                double hatInterval = (level >= 4) ? sp16 : sp16 * 2;
                double hatPhase = t % hatInterval;
                if (hatPhase < 0.02) {
                    double hp = hatPhase / 0.02;
                    double hEnv = Math.Exp(-hp * 30.0);
                    double hat = Math.Sin(2*Math.PI*8000*t) * 0.4
                               + Math.Sin(2*Math.PI*11000*t) * 0.3;
                    v += (float)(hat * hEnv * 0.18);
                }
            }

            // Bass line
            double bassPhase = t % (spb * 4);
            int bassStep = (int)(bassPhase / spb);
            double[] bassPattern = GetBassPattern(level, bassRoot);
            double bFreq = bassPattern[bassStep % bassPattern.Length];
            double bassEnv = Math.Exp(-(bassPhase % spb) / spb * 6.0);
            v += (float)(SynthWave("sine", bFreq, t) * bassEnv * 0.30);

            // Melody
            double melPhase = t % (sp16 * 16); // 1 bar = 16 16th notes
            int melStep = (int)(melPhase / sp16);
            if (ShouldPlayMelody(level, melStep)) {
                int noteIdx = GetMelodyNote(level, melStep);
                double mFreq = scaleFreqs[noteIdx % scaleFreqs.Length];
                double mEnv = Math.Exp(-(melPhase % sp16) / sp16 * 10.0);
                string wave = (level <= 2) ? "triangle" : (level <= 4) ? "square" : "sawtooth";
                v += (float)(SynthWave(wave, mFreq, t) * mEnv * 0.22);
            }

            // Pad/chord from level 3
            if (level >= 3) {
                double chordBar = t % (spb * 8);
                int chordIdx = (int)(chordBar / (spb * 4)) % 2;
                double[] chord = GetChord(level, chordIdx);
                foreach (double cf in chord) {
                    v += (float)(Math.Sin(2*Math.PI*cf*t) * 0.04);
                }
            }

            buf[i] = Math.Max(-1f, Math.Min(1f, v));
        }

        WriteWav(path, buf, SR);
    }

    static double SynthWave(string type, double freq, double t) {
        double phase = (t * freq) % 1.0;
        switch (type) {
            case "square":   return phase < 0.5 ? 1.0 : -1.0;
            case "sawtooth": return 2.0 * phase - 1.0;
            case "triangle": return phase < 0.5 ? (4*phase - 1) : (3 - 4*phase);
            default:         return Math.Sin(2 * Math.PI * phase);
        }
    }

    static double[] GetScale(int level) {
        // Pentatonic / diatonic ascending, pitched higher each level
        double root = 261.63 * Math.Pow(2, (level - 1) * 0.25); // C4 + quarter steps
        double[] ratios = { 1.0, 9.0/8, 5.0/4, 3.0/2, 5.0/3, 2.0 };
        double[] scale = new double[ratios.Length * 2];
        for (int i = 0; i < ratios.Length; i++) {
            scale[i] = root * ratios[i];
            scale[i + ratios.Length] = root * ratios[i] * 2;
        }
        return scale;
    }

    static double GetBassRoot(int level) {
        double[] roots = { 65.41, 73.42, 82.41, 87.31, 98.00, 110.00 };
        return roots[Math.Min(level - 1, roots.Length - 1)];
    }

    static double[] GetBassPattern(int level, double root) {
        if (level <= 2) return new double[] { root, root, root * 1.5, root };
        if (level <= 4) return new double[] { root, root * 1.25, root * 1.5, root * 1.25 };
        return new double[] { root, root * 1.5, root * 2, root * 1.5 };
    }

    static bool ShouldPlayMelody(int level, int step) {
        int[] pattern1 = { 0,0,0,0, 1,0,0,0, 0,0,0,0, 1,0,0,0 };
        int[] pattern2 = { 1,0,0,0, 1,0,0,0, 1,0,0,0, 1,0,0,0 };
        int[] pattern3 = { 1,0,1,0, 1,0,0,0, 1,0,1,0, 1,0,0,0 };
        int[] pattern4 = { 1,0,1,0, 1,0,1,0, 1,0,1,0, 1,0,1,0 };
        int[] pattern5 = { 1,1,1,0, 1,1,1,0, 1,0,1,1, 1,0,1,0 };
        int[] pattern6 = { 1,1,1,1, 1,1,1,1, 1,1,1,1, 1,1,1,1 };
        int[][] all = { pattern1, pattern2, pattern3, pattern4, pattern5, pattern6 };
        int[] pat = all[Math.Min(level - 1, all.Length - 1)];
        return pat[step % pat.Length] == 1;
    }

    static int GetMelodyNote(int level, int step) {
        int[][] seqs = {
            new int[] { 0,2,4,5 },
            new int[] { 0,2,4,5,7,5 },
            new int[] { 0,4,2,5,7,4,2,0 },
            new int[] { 7,5,4,2,0,2,4,5 },
            new int[] { 0,2,4,7,9,7,4,2 },
            new int[] { 9,7,5,4,2,0,4,7,9,11,9,7,5,4,2,0 }
        };
        int[] seq = seqs[Math.Min(level - 1, seqs.Length - 1)];
        return seq[step % seq.Length];
    }

    static double[] GetChord(int level, int idx) {
        double root = 261.63;
        if (idx == 0) return new double[] { root, root*1.25, root*1.5 };
        return new double[] { root*0.75, root, root*1.25 };
    }

    static void WriteWav(string path, float[] data, int sampleRate) {
        using (var fs = new FileStream(path, FileMode.Create))
        using (var bw = new BinaryWriter(fs)) {
            int dataLen = data.Length * 2;
            bw.Write(new char[]{'R','I','F','F'});
            bw.Write(36 + dataLen);
            bw.Write(new char[]{'W','A','V','E'});
            bw.Write(new char[]{'f','m','t',' '});
            bw.Write(16);
            bw.Write((short)1);          // PCM
            bw.Write((short)1);          // mono
            bw.Write(sampleRate);
            bw.Write(sampleRate * 2);    // byte rate
            bw.Write((short)2);          // block align
            bw.Write((short)16);         // bits per sample
            bw.Write(new char[]{'d','a','t','a'});
            bw.Write(dataLen);
            foreach (var s in data) {
                short v = (short)(Math.Max(-1f, Math.Min(1f, s)) * 32767);
                bw.Write(v);
            }
        }
    }
}
'@

Add-Type -TypeDefinition $csharp

$tracks = @(
    @{ num=1; bpm=90;  level=1 }
    @{ num=2; bpm=105; level=2 }
    @{ num=3; bpm=115; level=3 }
    @{ num=4; bpm=125; level=4 }
    @{ num=5; bpm=135; level=5 }
    @{ num=6; bpm=148; level=6 }
)

foreach ($t in $tracks) {
    $path = Join-Path $outDir "music_$($t.num).wav"
    Write-Host "생성 중: music_$($t.num).wav  ($($t.bpm) BPM, Level $($t.level))" -ForegroundColor Cyan
    [MusicGen]::Generate($path, $t.bpm, $t.level)
    Write-Host "  완료!" -ForegroundColor Green
}

Write-Host "`n=== 모든 오디오 파일 생성 완료! (총 12개) ===" -ForegroundColor Magenta
Write-Host "위치: $outDir" -ForegroundColor Yellow
