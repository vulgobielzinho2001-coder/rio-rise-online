# VAYRON ROYALE — Battle Royale mobile

Projeto Godot 4.4.1 para Android, renderer Compatibility e foco em aparelhos modestos. O nome exibido no projeto e no aplicativo Android é **VAYRON ROYALE**.

## Nova direção
VAYRON ROYALE é um **Battle Royale mobile original**, inspirado no ritmo de partidas, progressão competitiva e experiência de esquadrão de jogos do gênero. A referência de experiência inclui Free Fire, mas mapas, personagens, interface, nomes, artes, sons e identidade serão próprios.

## O que preservar
- Manter Nova Aurora e Vale Verde como base do mapa, adaptando seus setores para rotas de combate, saque, pontos elevados, abrigos e zonas de risco.
- Preservar o sistema climático existente: tornados, furacões, chuva, tempestade, granizo, relâmpagos e trovões.
- Preservar os efeitos climáticos sobre o mundo e os veículos de teste; não remover o trabalho já feito.
- Manter a ambientação urbana e pós-apocalíptica seletiva, sem transformar o mapa inteiro em ruínas.
- Priorizar desempenho em Android de entrada, com renderer Compatibility e efeitos escaláveis.

## Sistemas planejados
1. Lobby, fila e fluxo de partida.
2. Modos solo, dupla e esquadrão.
3. Patentes competitivas, temporadas, pontuação e estatísticas.
4. Saque, inventário de partida, equipamentos e raridades.
5. Zona segura dinâmica e rotas de deslocamento.
6. Personagens, roupas, animações, interface mobile e personalização.
7. Eventos climáticos integrados a partidas, com regras equilibradas e avisos visuais/sonoros.
8. Multiplayer autoritativo, contas, persistência e proteção contra trapaças.

## Primeira fundação implementada
- `scripts/battle_royale_progression.gd`: regras locais iniciais de pontos, patentes e estatísticas por temporada.
- `scripts/survival_rp_manager.gd`: protótipo anterior de sobrevivência/construção mantido no projeto, mas a evolução desse sistema está pausada enquanto o foco muda para Battle Royale.
- `scripts/weather_controller.gd`: sistema climático existente preservado.

A progressão de patentes atual é apenas uma base local de regras: ainda não possui contas, salvamento persistente, validação de resultados pelo servidor, leaderboard online ou interface de lobby. O multiplayer real precisa de infraestrutura de servidor antes de ser considerado funcional.

## Validação
- Executar validação de projeto e build Android em cada etapa.
- A compilação automática não substitui o teste visual e de jogabilidade em aparelho real.
- Não declarar uma funcionalidade pronta enquanto não estiver conectada e testada no jogo.
