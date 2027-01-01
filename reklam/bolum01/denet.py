import glob, sys, numpy as np, subprocess as sp
from faster_whisper import WhisperModel
m = WhisperModel('medium', device='cpu', compute_type='int8')
for f in sorted(sum((glob.glob(p) for p in sys.argv[1:]), [])):
    x = np.frombuffer(sp.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar','16000','-f','f32le','-'],capture_output=True).stdout, np.float32)
    s,_ = m.transcribe(x, language='tr', beam_size=5)
    print(f, round(len(x)/16000,2), ' '.join(t.text.strip() for t in s), flush=True)
