# Rio Rise Online — Google Auth e Governanca

## Estado real desta etapa

- A tela antiga de cadastro local com usuario/senha foi removida.
- A tela agora oferece somente o fluxo "Continuar com Google".
- O jogo nao considera um UID ou e-mail enviado pelo cliente como identidade verificada.
- O metodo `accept_backend_verified_google_identity` so pode ser chamado no servidor depois que um backend validar o ID token Google (assinatura, issuer, audience e expiracao).
- A integracao Firebase/Google ainda NAO esta operacional: faltam criar o projeto Firebase, configurar OAuth Android (package name + SHA-1/SHA-256), instalar/ligar o adaptador nativo e hospedar o backend de validacao. A tela informa essa pendencia em vez de fingir um login bem-sucedido.

## Fundador / ADM Lider

O UID imutavel da conta Google do fundador deve ser configurado no servidor em `rio_rise/founder_google_uid` depois do primeiro login validado. Nao usar nome de exibicao nem e-mail como chave de permissao. O campo fica vazio por padrao; portanto nenhum jogador recebe privilegio de fundador automaticamente.

## Hierarquia e moderacao

O autoload `RPGovernance` fornece:
- fundador (ADM Lider) identificado pelo UID Google configurado;
- cargos de moderador, administrador e ADM geral;
- concessao/revogacao de cargos exclusiva do fundador;
- rebaixamento, suspensao e remocao de administradores;
- banimento de conta e de IP, com duracao opcional;
- consulta de historico administrativo em arquivo JSONL append-only;
- verificacao de IP bloqueado quando um peer tenta conectar;
- desconexao imediata de sessoes online quando uma conta ou IP recebe banimento;
- conexoes ENet pendentes nao aparecem como jogadores: o avatar so e criado depois da identidade Google verificada;
- a lista de jogadores autenticados omite conexoes que ainda aguardam autenticacao.

## Limites importantes

Este modulo e uma primeira camada local do host Godot, sem painel administrativo dentro do jogo e sem backend dedicado. Os arquivos ficam em `user://` da maquina que hospeda a sessao e nao sao sincronizados entre servidores. O IP so pode ser bloqueado de forma confiavel no ponto de entrada do servidor; NAT, redes moveis e IP dinamico podem afetar outros jogadores. A validacao automatica Godot importa o projeto e executa a cena principal por alguns segundos; isso nao testa login Google real, rede publica, painel administrativo, instalacao em aparelho ou desempenho. Para producao, migrar contas, cargos, bans e auditoria para banco de dados/backend com controle de acesso, backups e logs protegidos contra alteracao.

## Configuracao ainda necessaria para ativar

1. Criar projeto Firebase e habilitar Google como provedor.
2. Registrar o aplicativo Android e configurar os fingerprints de assinatura.
3. Implementar/implantar endpoint HTTPS que valida ID tokens Google com Firebase Admin SDK.
4. Configurar no servidor o UID retornado apos autenticar a conta do fundador.
5. Ligar o adaptador Google nativo do Android ao endpoint e so entao liberar a entrada na cidade.
