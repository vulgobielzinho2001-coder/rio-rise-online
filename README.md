# VAYRON ROYALE — Battle Royale mobile

Projeto Godot 4.4.1 para Android, renderer Compatibility e foco em aparelhos modestos. O nome exibido no projeto e no aplicativo Android é **VAYRON ROYALE**.

## Direção do projeto
VAYRON ROYALE é um Battle Royale mobile original, inspirado no ritmo de partidas, na progressão competitiva e na organização de lobby de jogos do gênero. A referência de experiência inclui Free Fire, mas mapas, personagens, interface, nomes, artes, sons e identidade serão próprios.

## O que preservar
- Manter Nova Aurora e Vale Verde como base do mapa, adaptando seus setores para rotas de partida, pontos de interesse, abrigos e zonas de risco.
- Preservar o sistema climático existente: tornados, furacões, chuva, tempestade, granizo, relâmpagos e trovões.
- Preservar os efeitos climáticos sobre o mundo e os veículos de teste; não remover o trabalho já feito.
- Manter a ambientação urbana e pós-apocalíptica seletiva, sem transformar o mapa inteiro em ruínas.
- Priorizar desempenho em Android de entrada, com renderer Compatibility e efeitos escaláveis.

## Referência de experiência estudada
A documentação oficial da Garena descreve um fluxo de lobby com acessos a modos, perfil, amigos/equipe, progressão competitiva e áreas de coleção; também organiza as configurações em categorias como básicas, gráficos, áudio e personalização. VAYRON usará essa organização como referência de usabilidade, com implementação e identidade próprias.

## Sistemas planejados
1. Lobby com perfil, seleção de modo, atalhos e estado de equipe.
2. Fluxo de fila e partidas solo, dupla e esquadrão.
3. Patentes competitivas, temporadas, pontuação, estatísticas e recompensas.
4. Inventário de partida, coleta, equipamentos e raridades.
5. Zona segura dinâmica e rotas de deslocamento.
6. Personagens, roupas, animações, interface mobile e personalização.
7. Eventos climáticos integrados às partidas, com regras equilibradas e avisos visuais/sonoros.
8. Amigos, convites, formação de equipe e salas privadas.
9. Multiplayer autoritativo, contas, persistência e proteção contra trapaças.

## Implementado nesta etapa
- `scripts/battle_royale_lobby.gd`: primeira tela de lobby VAYRON ROYALE, com seleção visual Solo/Dupla/Esquadrão, acesso à tela de patente, entrada no mapa preservado e botão para reabrir o lobby.
- Configurações locais persistentes: escala de renderização 3D (Leve/Padrão), limite de 30/60 FPS e volume geral. As opções são salvas no aparelho.
- `scripts/battle_royale_progression.gd`: regras locais iniciais de pontos, patentes e estatísticas por temporada.
- `scripts/survival_rp_manager.gd`: protótipo anterior de sobrevivência/construção mantido no projeto, mas a evolução desse sistema está pausada enquanto o foco muda para Battle Royale.
- `scripts/weather_controller.gd`: sistema climático existente preservado.

## Limitações conhecidas — não declarar como pronto
- Os botões de modo ainda não iniciam partidas reais: fila, matchmaking, mapa de partida, equipes e multiplayer não estão conectados.
- A patente é uma base local em memória; ainda não há salvamento de conta, temporadas sincronizadas, recompensas ou ranking global.
- Amigos, convites, salas privadas, eventos, loja, coleção e personalização ainda precisam ser implementados.
- As configurações de HUD, controles e sensibilidade serão ligadas quando os sistemas correspondentes estiverem disponíveis.
- A compilação automática não substitui o teste visual e de jogabilidade em aparelho real.

## Validação
- Executar validação do projeto e build Android em cada etapa.
- Não declarar uma funcionalidade pronta enquanto não estiver conectada e testada no jogo.
