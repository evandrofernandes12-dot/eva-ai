Q=60/100.995 # uma batida de Midnight Cruiser (Zane Little Music)
INICIO=0.609+10*4*Q # compasso 10 da música: a melodia entra junto com o primeiro poder
B=3*Q
PODER=[("brunhild","Brunhild Trovão","Investida Viking","ATAQUE"),("zuzu","Zuzu","Abdução","ATAQUE"),("rexton","Rexton","Rugido do T-Rex","ATAQUE"),
("olaf","Olaf Barbagelo","Pista de Gelo","DEFESA"),("ugo","Ugo Pedrada","Pedra Rolante","FORÇA"),("runa","Vovó Runa","Truque da Vovó","TRAPAÇA"),
("cometa","Capitã Cometa","Velocidade da Luz","VELOCIDADE"),("farao","Faraó-9","Tempestade de Areia","DEFESA"),("kenzo","Kenzo-X","Corte do Vento","VELOCIDADE"),
("trixie","Trixie","Ovo Saltitante","FUGA"),("faisca","Faísca","Três Feitiços","VELOCIDADE"),("mamu","Mamu","Abraço de Mamute","TRAPAÇA")]
COR={"ATAQUE":(255,89,61),"TRAPAÇA":(191,92,255),"FORÇA":(240,160,80),"DEFESA":(54,184,232),"FUGA":(94,204,74),"VELOCIDADE":(255,181,38)}
PISTA=["tobo","salto","neon","templo","sdinos","sdoces","snaves","svideo"]
T_LOGO=5*Q;T_PODER=8*Q;T_PISTA=T_PODER+12*B;T_FIM=T_PISTA+8*Q;TOTAL=64*Q
