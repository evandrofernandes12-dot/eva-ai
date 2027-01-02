# Aplicativos Android

- **Bugrinho Aventura** = pasta `jogo` · **Adventure Race Turbo** = pasta `jogo-realista`
- O app abre o jogo guardado no aparelho. Ao abrir, olha a lista da versão neste repositório (`app/bugrinho.json`, `app/turbo.json`), baixa só os arquivos que mudaram e já abre atualizado. Sem internet, abre a última versão guardada.

## Depois de mexer em um jogo
    python3 app/monta.py lista
e enviar tudo ao GitHub. Não precisa gerar APK novo. **Sem refazer a lista, os apps não enxergam a mudança.**

## Gerar APK de novo
Só quando mudar `app/src`, os ícones ou `monta.py`: aumente `VERSAO_APP` e rode `python3 app/monta.py apk <sdk> <pasta da chave>`. Precisa da mesma chave de assinatura (o dono guarda; nunca vai para o GitHub), senão o Android recusa instalar por cima.
