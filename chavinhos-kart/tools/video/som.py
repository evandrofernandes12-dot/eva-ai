# trilha do vídeo: só a música, sem efeitos (os de corte e de poder eram feitos de ruído e chiavam)
import subprocess
from roteiro import *
subprocess.run(["ffmpeg","-v","error","-y","-ss",str(INICIO),"-t",str(TOTAL),"-i","mus/src/vila.mp3","-af",f"afade=t=in:d=0.02,afade=t=out:st={TOTAL-2.4}:d=2.4,volume=-1.5dB,alimiter=limit=0.89:level=0","-ar","44100","-ac","2","som.wav"],check=True)
