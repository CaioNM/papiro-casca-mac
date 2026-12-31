# Casca macOS do Papiro — etapa 1 (validação)

Este repositório contém **somente a casca**. Não coloque aqui o Motor, editais, conteúdo ou chaves.

A cada envio, o GitHub Actions:

1. compila o `Papiro.app` em um Mac (Apple Silicon e Intel);
2. insere telas de teste, assina e compacta **em um Windows**, com o mesmo script que você usará;
3. abre o resultado em um Mac duas vezes e confere assinatura, permissões, gravação de dados e criptografia.

Resultado: aba **Actions** do repositório. A foto da tela fica em `evidencias`.

Esse teste não substitui um Mac real: ele não reproduz o bloqueio de primeiro uso ("Abrir Mesmo Assim").

## Montar no seu Windows

1. Em **Actions**, abra a execução mais recente que passou e baixe o artefato `casca`.
2. Deixe o `casca.zip` na pasta Downloads.
3. No kit de montagem, dê dois cliques em `MONTAR.cmd`. Não precisa instalar nada.
