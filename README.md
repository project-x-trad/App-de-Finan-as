# Hello

**App no ar:** https://hello-app-d3iw.onrender.com (abra no celular ou no computador e toque em *Instalar*).

Mensageiro com chamadas de voz e de vídeo, no estilo do WhatsApp. Funciona no navegador e **instala como app** no Android, no iPhone/iPad e no computador (Windows, Mac, Linux). É um PWA, então não precisa de loja de aplicativos. Tudo usa serviços gratuitos.

## O que o Hello já faz

| Área | Funções |
|---|---|
| Conta | Cadastro com nome de usuário e senha (criptografada com scrypt), login em vários aparelhos ao mesmo tempo, foto de perfil, nome, bio, troca de senha, sair dos outros aparelhos, apagar conta |
| Conexões | Radar orbital do Órbita, agora real: cada pessoa abre uma "rodinha" com uma intenção (Café & Papo, Barzinho…) que dura 6 h; quem toca entra na conversa em grupo; distância de até 50 km se a localização for permitida; "Salvar Grupo" leva a rodinha para a aba Grupos |
| Privacidade | Desligar confirmação de leitura (como no WhatsApp) e sair do radar |
| Contatos | Busca por nome ou @usuário, link de convite (`/?add=usuario`) que abre a conversa direto |
| Conversas | Mensagens em tempo real, ✓ enviado, ✓✓ entregue, ✓✓ azul lido, "digitando…" e "gravando áudio…", online/visto por último, não lidas com contador, fixar, silenciar, limpar conversa, busca, filtros (Tudo/Não lidas/Grupos), rascunho salvo por conversa |
| Mensagens | Texto com links clicáveis e emoji grande, **fotos** (comprimidas automaticamente), **vídeos**, **documentos** (até 16 MB), **mensagem de voz** com onda sonora, foto pela câmera, responder (citação clicável), reagir (❤️👍😂😮😢🙏), editar (até 15 min), apagar para todos, copiar, baixar, compartilhar, colar imagem, arrastar e soltar arquivos |
| Emojis e figurinhas | Painel igual ao do WhatsApp dentro da conversa: 1.870 emojis com categorias, busca em português (até "joinha", "kkk", "amém"), recentes e tom de pele (segure o emoji); emojis do Google iguais em Android e PC (no iPhone ficam os da Apple). Figurinhas: 99 emojis animados grandes, "Criar figurinha com foto", salvar figurinha recebida e remover (segure) |
| Chamar atenção | Como no antigo Messenger: 📳 faz a tela da outra pessoa tremer, vibrar e tocar um som (limite de 1 a cada 10 s) |
| Grupos | Criar com foto e nome, adicionar/remover participantes, tornar admin, renomear, trocar foto, sair do grupo, mensagens de sistema ("Fulano adicionou…") |
| Chamadas | **Voz e vídeo 1 a 1** (WebRTC, ponto a ponto), tela de chamada recebida com toque e vibração, aceitar/recusar, silenciar microfone, ligar/desligar câmera durante a chamada (inclusive transformar voz em vídeo), trocar câmera frontal/traseira, trocar saída de áudio, minimizar a chamada, cronômetro, reconexão automática, "ocupado", chamada perdida, histórico de chamadas com retorno, registro da chamada dentro da conversa |
| Notificações | Push de mensagens, chamadas e chamadas perdidas mesmo com o app fechado (Web Push com chaves VAPID geradas sozinhas), contador no ícone do app, sons |
| App | Instalável (manifesto + service worker), funciona offline para abrir, tema claro/escuro/automático, layout de 2 colunas no computador, botão "Instalar" com instruções para iPhone |

## O que ainda falta para igualar o WhatsApp

Verifiquei item por item. Estas funções **não** estão nesta versão:

1. **Criptografia de ponta a ponta nas mensagens.** As chamadas já são criptografadas (WebRTC/DTLS-SRTP), mas as mensagens ficam legíveis no servidor. Seria preciso implementar o protocolo Signal.
2. **Chamadas em grupo.** Hoje as chamadas são só 1 a 1. Para grupo seria preciso uma malha de até 4 pessoas ou um servidor SFU (ex.: LiveKit, que tem plano gratuito).
3. **Status/Stories** (fotos que somem em 24 h).
4. **Cadastro por número de telefone com SMS e sincronização da agenda.** SMS custa dinheiro, por isso o cadastro usa nome de usuário.
5. **Encaminhar mensagens, mensagens favoritas, enquetes, figurinhas, GIFs, localização e contatos.**
6. **Mensagens temporárias, visualização única e bloqueio/denúncia de usuários.**
7. **Backup/exportação de conversas e recuperação de senha por e-mail.**
8. **Apps nativos nas lojas.** O PWA instala direto pelo link; para publicar na Play Store dá para gerar um APK grátis pelo [PWABuilder](https://www.pwabuilder.com). A App Store da Apple exige conta paga de US$ 99/ano.
9. **Toque de chamada com o iPhone bloqueado.** No iOS, uma chamada chega como notificação; não toca como chamada nativa (CallKit só existe para apps nativos).

## Colocar online de graça (cerca de 10 minutos)

Você vai usar três serviços gratuitos: **GitHub** (guarda o código), **Neon** (banco de dados permanente) e **Render** (servidor com HTTPS).

1. **GitHub:** crie um repositório chamado `hello` e envie esta pasta para ele.
2. **Neon** ([neon.tech](https://neon.tech)): crie uma conta grátis e um projeto, depois copie a *Connection string* (começa com `postgresql://`).
3. **Render** ([render.com](https://render.com)): entre com o GitHub e escolha **New → Blueprint**. Selecione o repositório `hello`. Quando pedir `DATABASE_URL`, cole a URL do Neon. Clique em **Apply**.
4. Em uns 3 minutos o Render mostra o endereço, por exemplo `https://hello-xxxx.onrender.com`. Esse é o link do app: quem abrir consegue usar e instalar.

> **Limites do plano grátis:** o servidor do Render "dorme" depois de 15 min sem uso, e o primeiro acesso depois disso demora uns 50 segundos para acordar. Para evitar isso, cadastre o link em um monitor gratuito (ex.: UptimeRobot) que acessa `/healthz` a cada 10 min. O Neon grátis guarda 0,5 GB (fotos e áudios ficam no banco).

### Chamadas em redes de operadora (recomendado)

Na maioria das redes a chamada conecta direto. Em alguns 4G/5G e redes corporativas é preciso um servidor TURN para repassar o áudio e o vídeo. Opções grátis: **Metered Open Relay** (20 GB/mês) ou **Cloudflare Realtime TURN**. Crie a conta e preencha no Render:

```
TURN_URLS=turn:SEU_HOST:80,turn:SEU_HOST:443?transport=tcp
TURN_USERNAME=...
TURN_CREDENTIAL=...
```

## Instalar no aparelho

- **Android (Chrome):** abra o link → aparece "Instalar" (ou menu ⋮ → *Instalar app*).
- **iPhone/iPad (Safari):** botão Compartilhar → *Adicionar à Tela de Início*. Depois ative as notificações em Ajustes do Hello (iOS 16.4 ou superior).
- **Computador (Chrome/Edge):** ícone ⊕ na barra de endereço → *Instalar*.

## Rodar no seu computador

```bash
npm install
npm start          # http://localhost:3000 (usa SQLite em data/hello.db)
```

Requer Node.js 22.5 ou superior. Sem `DATABASE_URL`, o Hello usa SQLite local. Com `DATABASE_URL`, usa PostgreSQL.

## Estrutura

```
server.js        API REST + Socket.IO (mensagens, presença, sinalização das chamadas, push)
db.js            PostgreSQL (DATABASE_URL) ou SQLite local
public/index.html, styles.css, app.js   o aplicativo
public/sw.js     service worker (instalação, cache, notificações)
public/manifest.webmanifest, icons/     dados do app instalável
render.yaml, Dockerfile                 publicação
```

## Créditos de recursos gratuitos

- Emojis: fonte **Noto Color Emoji** (Google, SIL Open Font License 1.1).
- Figurinhas animadas: **Noto Animated Emoji** (Google, CC BY 4.0).
- Nomes e palavras-chave dos emojis em português: **emojibase-data** (MIT).
