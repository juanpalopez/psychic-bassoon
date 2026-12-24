# the shipped map from step 7's PNG: python3 map_webp.py orc_v3_512.png orc.webp
# the settings give the shipped bytes with cwebp 1.6.0
import subprocess,sys
src,dst=sys.argv[1:3]
subprocess.run(['cwebp','-quiet','-q','78','-m','6','-sharp_yuv',src,'-o',dst],check=True)
