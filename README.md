# RP — Rio Rise Online

Projeto de jogo 3D desenvolvido com Godot 4, com foco em Android.

## Implementado nesta etapa

- Mapa regional de 70 km × 70 km, organizado em 7 × 7 setores de terreno de 10 km, com cinco cidades posicionadas e ligadas por rodovias: Rio Rise (capital), Santa Luzia, Vale Verde, Porto Dourado e Serra Azul. As quatro cidades regionais receberam malha de ruas coletoras, calçadas, quatro bairros identificados e pequenas praças arborizadas; a capital recebeu uma malha viária local e zonas urbanas sinalizadas. A expansão é procedural e ainda precisa de revisão visual e otimização no Android.
- Ciclo dinâmico de dia e noite com relógio no HUD, mudança de iluminação e acionamento automático dos postes durante a noite.\n- Estado global do jogo registrado como autoload.
- Dinheiro inicial e carteira persistidos em arquivo local do jogo.
- Inventário com contagem de itens e sinais de atualização.
- Catálogo inicial da loja de eletrônicos: celular básico, caixa de som, paredão e drone de reconhecimento.
- Compra com validação de saldo e gravação automática do progresso.
- HUD móvel com direcional virtual, correr, pular, loja, ações de veículo/drone/missão e minimapa em tempo real com posição do jogador, loja, casa, banco, praça e os seis pontos possíveis de entrega; o destino ativo recebe destaque visual.
- Interface da loja com preços e compra dos produtos.
- Expansão visual do bairro: ruas, cruzamento, calçadas, fachadas, árvores e postes; adicionadas dezessete residências exteriores distintas com telhados, portas, janelas, calçadas de acesso e colisão física. O mapa foi ampliado para incluir Nova Aurora, conectada por uma avenida, com prédios comerciais, iluminação pública e praça com jardim, bancos e fonte decorativa.
- Colisão física do terreno para manter o personagem apoiado no chão.
- Direcional virtual redesenhado por script próprio.
- Primeira loja física interna: piso, paredes, teto, balcão de atendimento, prateleiras, vitrines, identificação visual e iluminação interna.
- Primeira casa acessível com ambientes identificados: sala, cozinha, quarto e banheiro, mobiliário básico e iluminação interna.
- Interação contextual nas entradas: o personagem precisa chegar perto da porta da loja ou da casa; os pontos de chegada foram ajustados para dentro dos pisos dos interiores e a saída restaura a posição externa.

## Funcionalidades adicionadas

- Trânsito ambiente com dez carros de cores variadas circulando continuamente pelas avenidas do bairro inicial e de Nova Aurora, em faixas separadas e sem colisões com o jogador. Os veículos respeitam os semáforos nos três cruzamentos, incluindo a interseção da avenida central de Nova Aurora. A aproximação dos sinais usa frenagem e retomada graduais para reduzir paradas bruscas.
- Faixas de pedestres e linhas de retenção pintadas nos três cruzamentos sinalizados, com marcações alinhadas às pistas horizontais e verticais.
- Estacionamento de rua nas avenidas do bairro inicial e de Nova Aurora, com vagas demarcadas e doze veículos estacionados de cores variadas. O jogador também pode usar o botão ESTACIONAR para alinhar o próprio carro em uma das dezesseis vagas sinalizadas, desde que esteja dentro da vaga e praticamente parado; a posição fica salva e é mantida ao sair do veículo.
- Semáforos visuais e funcionais nos três cruzamentos: alternância automática entre os fluxos horizontais e verticais e parada dos carros antes da área de conflito, tanto no bairro inicial quanto em Nova Aurora.\n- Pedestres em movimento nas calçadas dos bairros e de Nova Aurora, com aparência variada e rotas contínuas. Seis pedestres adicionais atravessam as ruas pelas faixas sinalizadas nos três cruzamentos, ligando as calçadas dos dois lados. Eles aguardam a fase segura do semáforo e verificam se há veículos próximos antes de iniciar a travessia. Cada cruzamento também recebeu semáforos exclusivos para pedestres, com luzes vermelha e verde sincronizadas ao ciclo dos veículos. Enquanto aguardam na calçada, os NPCs olham para os carros que se aproximam ou para a via antes de atravessar. O botão CONVERSAR permite falar com o pedestre mais próximo a até 5,5 metros; cada personagem oferece dicas sobre lojas, entregas, veículos, casa, GPS e pontos da cidade. As falas alternam para evitar repetir sempre a mesma frase.
- Trabalhos oferecidos por pedestres: o botão TRABALHO oferece doze contratos variados (documentos, encomendas, peças, suprimentos, comida, medicamentos, ferramentas, material escolar e móveis), com destino, marcador azul, rota no GPS, distância no HUD e pagamento de R$ 600 a R$ 1.100 ao chegar. O jogador só pode manter um trabalho de pedestre por vez; o servidor online também impede iniciar um segundo contrato antes de concluir o primeiro. Os pagamentos online são conferidos pelo servidor no destino.

- Garagem/oficina em Nova Aurora: permite guardar e retirar o carro pela entrada; o estado guardado e a posição do veículo são persistidos. Colisões fortes durante a direção reduzem a condição do carro e prejudicam gradualmente velocidade e aceleração; com 0% o motor não traciona. O botão REPARAR restaura 100% mediante pagamento proporcional, quando o jogador está a pé junto à garagem.

- Buzina do carro com som gerado pelo próprio jogo, audível no ambiente próximo; botão BUZINA no HUD e uso restrito enquanto o personagem está dirigindo.


- Sistema de combustível do carro: consumo durante a condução, tanque salvo no progresso, aviso quando acaba, posto de gasolina em Nova Aurora, marcador no minimapa e abastecimento sob demanda pelo botão ABASTECER, cobrado proporcionalmente a R$ 3 por ponto percentual de combustível (tanque cheio: R$ 300).

## Ainda em desenvolvimento

- Celular do personagem com menu de aplicativos desbloqueado após comprar o celular básico: atalhos para mapa, carreira, banco e loja de eletrônicos.\n- Aplicativo GPS no celular com destino da entrega, distância e direção geral atualizados em tempo real; o minimapa desenha a linha direta até o destino ativo.\n- GPS do celular com destinos rápidos selecionáveis: loja de eletrônicos, casa do jogador, banco e praça de Nova Aurora; exibe distância/direção e desenha rota personalizada no minimapa, com opção de limpar o destino.

- Expansão da cidade detalhada, novos bairros, variedade de casas e interiores acessíveis. Nova Aurora já possui primeira área externa explorável; interiores e atividades próprias do distrito continuam pendentes.
- Melhorias de arquitetura e decoração dos interiores, portas físicas e sistema de propriedade das casas.
- Primeiro carro dirigível com modelo visual, aceleração e ré pelo eixo vertical do direcional, esterçamento pelo eixo horizontal e entrada/saída por proximidade.\n- Faróis dianteiros do carro com iluminação projetada à frente, acendendo automaticamente ao anoitecer e apagando durante o dia. O carro fica estacionado no local onde o jogador desce, e sua posição é salva para continuar no mesmo lugar ao reabrir o jogo.
- Mais modelos de veículos dirigíveis, tráfego com comportamento avançado e expansão de pedestres e atividades urbanas.
- Mochila visual e uso de itens.
- Banco de Nova Aurora com caixa eletrônico, depósitos e saques de R$ 500, saldo bancário separado e persistência do dinheiro guardado.\n- Sistema inicial de entregas com seis destinos identificados por nome (Centro, bairros e dois distritos de Nova Aurora), marcador reposicionado a cada missão, aviso do destino no aceite e na conclusão, distância em metros atualizada no HUD durante a missão, conclusão por proximidade e recompensa de R$ 750 por entrega. O total de entregas concluídas e o dinheiro ganho com entregas são salvos no progresso; o HUD mostra a quantidade de entregas realizadas. A tela Minha Carreira exibe a profissão, a classificação por entregas (Novato, Entregador, Profissional, Entregador Elite e Lenda das Ruas), a meta do próximo nível, os ganhos acumulados e o saldo atual.
- Posição do personagem salva automaticamente a cada cinco segundos enquanto está a pé no mundo exterior; ao reabrir o jogo, o jogador retorna ao último ponto salvo. O salvamento é pausado dentro de interiores, durante a pilotagem do drone ou enquanto dirige para evitar reaparecimento em posições inconsistentes.
- Celular do jogador com aplicativos e navegação avançada (pendentes); minimapa básico já integrado ao HUD.
- Primeiro drone de reconhecimento controlável: exige possuir o item comprado na loja, alterna para uma câmera em primeira pessoa no drone e usa o direcional para avançar, recuar e girar, com botões de segurar para subir e descer. A pilotagem ainda precisa de teste no Godot.
- Testes de interação em aparelho Android, validação dos controles do drone e otimização mobile. A verificação automatizada no Godot 4.4.1 já passou na importação, análise dos scripts e inicialização breve da cena.

## Estado do APK

O APK ainda não foi gerado nem validado. A compilação será feita depois que o jogo estiver desenvolvido e testado; o protótipo atual não é considerado o jogo completo.


## Multiplayer — primeira etapa de implementação

- Adicionado o autoload `RPNetwork` com transporte ENet: permite iniciar uma sessão como servidor ou conectar a um servidor por endereço IP, usando a porta UDP 2456 e limite de 32 conexões.
- Adicionada interface ONLINE no HUD mobile para informar nome, IP, hospedar, conectar e desconectar.
- Jogadores conectados são representados por avatares remotos com identificação acima do personagem; posição e rotação são transmitidas periodicamente.
- Adicionado chat de texto compartilhado entre os participantes da sessão.
- Esta etapa é a fundação de conexão, presença e chat. Carteira, inventário, veículos, casas e profissões ainda não estão sincronizados pelo servidor. Para partidas pela internet, o servidor precisa estar hospedado em uma máquina acessível e a porta UDP 2456 liberada; 127.0.0.1 serve apenas para testes na mesma máquina.
- A sincronização atual é uma primeira implementação e ainda precisa de testes com dois clientes reais, validação de autoridade/anti-trapaça, reconexão e persistência centralizada antes de ser considerada multiplayer pronto.

- A lista de jogadores agora é reenviada quando alguém entra, incluindo nomes e última posição conhecida; nomes escolhidos pelos participantes são atualizados nos avatares já conectados. A remoção do jogador também limpa seu registro de posição quando ele sai. Essa melhoria cobre entrada tardia e atualização de identificação, mas ainda requer teste em rede real.


### Perfis econômicos por jogador na sessão online

- O estado de carteira, saldo bancário, inventário e carreira de cada participante é enviado ao servidor quando o jogo salva o progresso.
- O servidor mantém um espelho separado por ID de conexão, sanitizando os campos e limitando quantidades/valores recebidos.
- Ao desconectar, o perfil temporário da sessão é removido do servidor; o progresso local continua salvo no aparelho.
- **Limitação atual:** isso é replicação de perfil para a sessão, não economia autoritativa nem persistência central entre sessões. O servidor ainda precisa passar a validar compras, pagamentos, depósitos/saques e recompensas antes de liberar partidas públicas.


### Operações econômicas verificadas pelo servidor (primeira etapa)

- Compras na loja de eletrônicos são solicitadas ao servidor, que confere o catálogo, o saldo registrado e a proximidade do estabelecimento antes de debitar e adicionar o item.
- Depósitos e saques de R$ 500 passam pelo servidor, que verifica saldo, limite da operação e proximidade do caixa eletrônico.
- O servidor devolve o perfil atualizado; o cliente aplica a resposta e atualiza carteira, inventário e histórico bancário.
- Perfis já registrados não podem ser sobrescritos por novos snapshots enviados pelo cliente durante a sessão.
- **Limitações que permanecem:** o primeiro perfil da sessão ainda é inicializado com dados locais do aparelho; recompensas de trabalho/entrega e outras despesas ainda não foram migradas para validação integral no servidor; não existe persistência central de contas entre sessões. Portanto, esta etapa melhora a validação das compras e do banco, mas ainda não representa uma economia online totalmente protegida contra trapaças.


### Recompensas de entregas e trabalhos validadas pelo servidor

- A conclusão de entregas online agora exige uma entrega ativa e que a posição sincronizada do jogador esteja próxima do destino esperado pelo servidor.
- O servidor calcula a recompensa usando a progressão de entregas registrada no perfil da sessão e atualiza carteira, entregas concluídas e ganhos acumulados.
- Trabalhos iniciados com os NPCs registram o tipo de tarefa no servidor; o pagamento só é liberado quando o jogador está próximo do destino correspondente.
- Cancelar uma entrega também informa o servidor, impedindo que a tarefa cancelada permaneça ativa.
- **Limitações:** a posição ainda é reportada pelo cliente e precisa de validação física/antitrapaça mais forte. Os perfis ficam apenas na memória do servidor durante a sessão; ainda não há autenticação de contas nem banco de dados persistente entre partidas. A economia ainda não deve ser considerada pronta para um servidor público competitivo.


### Contas online e perfis persistentes no servidor (primeira versão)

- A tela ONLINE agora permite criar conta ou entrar com usuário e senha depois de conectar ao servidor.
- O servidor valida o cadastro/login, impede duas conexões simultâneas com a mesma conta e não aceita mais o perfil inicial enviado pelo cliente como fonte de saldo/inventário.
- Contas e perfis são gravados em `user://rp_accounts.json` na máquina que está hospedando a partida. O perfil autenticado é carregado no aparelho ao entrar.
- Compras, operações bancárias e recompensas online já validadas pelo servidor atualizam o perfil da conta e são salvas no arquivo do host.
- Usuário: 3 a 18 caracteres (letras ASCII, números e underscore). Senha: 6 a 64 caracteres. A senha não é armazenada em texto puro; o arquivo guarda salt e hash SHA-256.
- **Limitações importantes:** esta é uma primeira camada de autenticação, ainda sem recuperação de senha, TLS, limitação de tentativas, banco de dados externo ou backup automático. O arquivo fica no dispositivo do anfitrião e pode ser perdido se ele apagar os dados do jogo. SHA-256 simples não substitui uma função de derivação de senha moderna como Argon2id/bcrypt. Não usar ainda para contas com dados sensíveis ou servidor público competitivo.

- As RPCs de movimentação, chat, compras, banco, entregas e trabalhos agora exigem que a conexão tenha autenticado uma conta. O envio de snapshots econômicos arbitrários pelo cliente foi removido; o perfil carregado pelo servidor é a fonte usada nas operações online.


### Propriedade compartilhada entre jogadores online

- A casa principal agora tem um único proprietário global por servidor, salvo no arquivo `user://rp_accounts.json` do anfitrião.
- A compra online custa R$ 12.000 e é validada pelo servidor pela localização e pelo saldo do jogador.
- O nome do proprietário é transmitido aos jogadores conectados e aparece na placa da casa; outros jogadores não conseguem comprar um imóvel que já tenha dono.
- A posse também é incluída no perfil autenticado do jogador, para que o dono continue reconhecido ao entrar novamente.
- Esta etapa sincroniza a propriedade da casa. Os veículos pessoais ainda não foram convertidos em entidades compartilhadas com posse e controle de rede; isso fica para uma próxima etapa.


### Economia online — transferências entre jogadores

- O banco permite transferir dinheiro diretamente entre contas de jogadores conectados, usando o nome de usuário e o saldo bancário.
- A operação é validada no servidor: destinatário precisa estar online e autenticado, o remetente precisa ter saldo suficiente e o valor é limitado a R$ 1.000.000 por transferência.
- O servidor debita e credita os dois perfis, registra a movimentação no histórico bancário de ambos e persiste as alterações no arquivo de contas do anfitrião.
- A interface do banco recebeu campos para usuário destinatário e valor da transferência.
- Esta é uma primeira expansão da economia entre jogadores. Ainda faltam empresas administradas por jogadores, salários, impostos, aluguel, mercado de itens, cofres de família e auditoria/limites contra abuso em escala pública.


### Sistema de famílias — primeira etapa da economia compartilhada

- Jogadores online podem criar uma família ou entrar em uma família existente pelo painel do banco.
- Cada família tem nome, líder, lista de membros e cofre compartilhado persistido no arquivo de dados do servidor anfitrião.
- Membros podem contribuir com R$ 500 do saldo bancário para o cofre.
- Nesta primeira versão, somente o líder pode retirar R$ 500 do cofre; todas as operações são validadas pelo servidor.
- A filiação e o saldo do cofre são carregados no perfil do jogador e exibidos no painel.
- Limitação desta etapa: ainda não há convites/aprovação, cargos, saída/expulsão, histórico completo do cofre, empresas ou guerras por território. O cofre ainda é um recurso básico e não deve ser considerado o sistema completo de famílias.


### Guerras de famílias — primeira etapa implementada

- Agenda diária de sete guerras de território às 10h, 12h, 14h, 16h, 18h, 20h e 22h, usando o relógio local do servidor anfitrião.
- Aviso automático no chat cinco minutos antes e anúncios de início e encerramento.
- Sete áreas de disputa em pontos diferentes do mapa.
- Área de 22 metros marcada por círculo vermelho pulsante no mundo e no minimapa.
- Pontuação por presença de membros de família na zona: um ponto por membro a cada cinco segundos, validado pelo servidor a partir das posições sincronizadas.
- Placar de famílias sincronizado aos clientes e exibido no HUD.
- Esta primeira etapa ainda não implementa eliminações, premiação automática, carregamento de contêineres, caixas ou veículos de família. O horário depende do relógio local do anfitrião; servidor dedicado com fuso configurado será necessário para horário global consistente.


### Limites adicionais da economia online

- O servidor recusa compras que ultrapassem 999 unidades do mesmo produto por jogador.
- Depósitos verificam o limite máximo do saldo bancário antes de debitar a carteira; saques verificam o limite da carteira antes de debitar o banco.
- Transferências recusam créditos que fariam o saldo bancário do destinatário ultrapassar R$ 2 bilhões.
- O cofre familiar verifica o limite de saldo tanto em contribuições quanto em retiradas.
- Essas validações reduzem inconsistências por valores extremos, mas não substituem testes de rede com vários clientes nem uma auditoria completa contra trapaças.


### Carreira de serviços urbanos

- Cada trabalho aceito com pedestres e concluído soma um serviço à carreira do jogador; a recompensa recebida também entra no total acumulado dessa atividade.
- Progressão persistente: Novato (início), Trabalhador (5 serviços), Profissional (15), Especialista (30) e Lenda do Trabalho (60).
- A contagem e os ganhos ficam salvos no progresso local e no perfil autenticado do servidor. No modo online, a conclusão e a progressão são registradas pelo servidor junto com o pagamento.
- Ao concluir um serviço offline ou online, o jogador recebe uma mensagem com sua classificação e a meta do próximo nível.
- Perfis antigos começam com zero serviços e mantêm os dados anteriores; os novos campos são opcionais durante a migração.


### Bônus diário de login

- A tela Minha Carreira inclui um bônus diário resgatável uma vez por dia no modo offline. O valor começa em R$ 500 e aumenta R$ 250 por dia consecutivo, até R$ 2.000; a sequência e o total recebido ficam salvos no aparelho. O botão bloqueia novo resgate no mesmo dia e impede ultrapassar o limite da carteira. O recurso online permanece desativado até receber validação e persistência autoritativas no servidor.
