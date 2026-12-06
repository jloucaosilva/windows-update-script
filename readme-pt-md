\# 🔄 Windows Auto-Updater (Winget + Store + Windows Update)



Script em PowerShell totalmente autónomo para atualizar o sistema operativo e todas as aplicações instaladas no Windows de uma só vez, sem necessidade de intervenção manual a meio do processo.



\---



\## 🎯 O que este script faz e porquê?



Manter um PC Windows atualizado exige normalmente abrir três ferramentas diferentes (Terminal/Winget, Microsoft Store e Definições do Windows Update), clicar em várias confirmações e esperar que cada etapa termine antes de iniciar a seguinte.



Este script automatiza todo esse fluxo numa única execução:



1\. \*\*Autoverificação e Preparação do Ambiente:\*\*

&#x20;  \* \*\*Política de Scripts:\*\* Verifica se o Windows permite correr scripts (`ExecutionPolicy`) e ajusta para `RemoteSigned` caso esteja bloqueado.

&#x20;  \* \*\*PowerShell 7:\*\* Se a máquina ainda não tiver o PowerShell 7 (`pwsh`) instalado, o script obtém a versão estável mais recente diretamente do \*\*GitHub oficial\*\*, instala-a silenciosamente e transfere a execução para lá.

&#x20;  \* \*\*Winget:\*\* Verifica se o Gestor de Pacotes do Windows está ativo (e tenta registá-lo caso esteja em falta).

2\. \*\*Escolha Inicial de Energia:\*\*

&#x20;  \* Pergunta logo no arranque o que fazer quando tudo terminar: \*\*Reiniciar (`R`)\*\*, \*\*Encerrar/Desligar (`E`)\*\* ou \*\*Manter o PC ligado (`S`)\*\*. Permite deixar o computador a trabalhar sozinho.

3\. \*\*Atualização em 3 Etapas Silenciosas:\*\*

&#x20;  \* \*\*\[1/3] Aplicações (Winget):\*\* Atualiza os repositórios e instala todas as atualizações de programas disponíveis, aceitando automaticamente todos os termos e licenças (`--accept-source-agreements`, `--accept-package-agreements`, `--disable-interactivity`).

&#x20;  \* \*\*\[2/3] Microsoft Store:\*\* Atualiza as aplicações da Store via catálogo `msstore` e força a verificação em segundo plano das aplicações UWP do sistema.

&#x20;  \* \*\*\[3/3] Windows Update:\*\* Instala/importa o módulo oficial `PSWindowsUpdate`, procura, descarrega e instala todas as atualizações do Windows, bloqueando reinícios prematuros até que o script conclua todas as etapas.

4\. \*\*Recuperação Automática (Anti-Fecho):\*\*

&#x20;  \* Se o Winget atualizar o próprio \*\*PowerShell 7\*\* ou o \*\*Windows Terminal\*\*, o instalador fecha a janela atual abruptamente. Para evitar que o processo fique a meio, o script cria um processo vigia em segundo plano e uma Tarefa Agendada temporária que reabre o script automaticamente como Administrador e retoma exatamente na etapa onde ficou, mantendo a escolha inicial guardada.



\---



\## ⚠️ Avisos Importantes



\* \*\*Privilégios de Administrador:\*\* Este script \*\*exige permissões de Administrador\*\* para instalar atualizações do sistema, modificar pacotes e gerir o Windows Update. Ao iniciar, irá solicitar elevação (UAC) automaticamente.

\* \*\*Reinício / Encerramento Forçado:\*\* Se escolheres as opções `R` (Reiniciar) ou `E` (Encerrar), o computador executará a ação \*\*10 segundos após o fim das atualizações\*\* (`-Force`). Guarda todos os teus trabalhos antes de iniciar o script.

\* \*\*Primeira Execução:\*\* Na primeira vez que correres o script numa máquina limpa, poderá demorar mais 1 a 2 minutos enquanto instala o PowerShell 7 e o módulo `PSWindowsUpdate`.



\---



\## 🚀 Como Instalar e Criar um Atalho no Ambiente de Trabalho (Duplo Clique)



Por razões de segurança, o Windows abre ficheiros `.ps1` no Bloco de Notas quando fazes duplo clique. Para o executares como um programa normal com \*\*duplo clique\*\*, cria um atalho seguindo estes passos:



\### Passo 1: Guardar o Script numa pasta fixa

Guarda o ficheiro do script numa pasta permanente do teu computador (evita deixá-lo na pasta \*Transferências\* para não o apagares sem querer).

\* \*\*Exemplo de localização:\*\* `C:\\Scripts\\AutoUpdate.ps1`



\### Passo 2: Criar o Atalho

1\. Vai ao \*\*Ambiente de Trabalho\*\*, clica com o \*\*botão direito do rato\*\* num espaço vazio.

2\. Escolhe \*\*Novo\*\* > \*\*Atalho\*\*.



\### Passo 3: Configurar a Localização (Destino)

No campo \*\*"Escreva a localização do item"\*\*, cola o seguinte comando (ajustando o caminho do exemplo para o local onde guardaste o teu ficheiro):



```text

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\\Scripts\\AutoUpdate.ps1"

