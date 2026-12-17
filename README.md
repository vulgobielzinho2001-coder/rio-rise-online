# Rio Rise Online — Battle Royale mobile

Projeto Godot 4.4.1 para Android, renderer Compatibility e foco em aparelhos modestos.

## Nova direção
Rio Rise Online passa a ser um **Battle Royale mobile original**, inspirado no ritmo de partidas, progressao competitiva e experiencia de esquadrao de jogos do genero. A referencia de experiencia inclui Free Fire, mas mapas, personagens, interface, nomes, artes, sons e identidade serao proprios.

## O que preservar
- Manter Nova Aurora e Vale Verde como base do mapa, adaptando seus setores para rotas de combate, saque, pontos elevados, abrigos e zonas de risco.
- Preservar o sistema climatico existente: tornados, furacoes, chuva, tempestade, granizo, relampagos e trovoes.
- Preservar os efeitos climaticos sobre o mundo e os veiculos de teste; nao remover o trabalho ja feito.
- Manter a ambientacao urbana e pos-apocaliptica seletiva, sem transformar o mapa inteiro em ruinas.
- Priorizar desempenho em Android de entrada, com renderer Compatibility e efeitos escalaveis.

## Sistemas planejados
1. Lobby, fila e fluxo de partida.
2. Modos solo, dupla e esquadrao.
3. Patentes competitivas, temporadas, pontuacao e estatisticas.
4. Saque, inventario de partida, equipamentos e raridades.
5. Zona segura dinamica e rotas de deslocamento.
6. Personagens, roupas, animacoes, interface mobile e personalizacao.
7. Eventos climaticos integrados a partidas, com regras equilibradas e avisos visuais/sonoros.
8. Multiplayer autoritativo, contas, persistencia e protecao contra trapaças.

## Primeira fundacao implementada
- `scripts/battle_royale_progression.gd`: regras locais iniciais de pontos, patentes e estatisticas por temporada.
- `scripts/survival_rp_manager.gd`: prototipo anterior de sobrevivencia/construcao mantido no projeto, mas a evolucao desse sistema esta pausada enquanto o foco muda para Battle Royale.
- `scripts/weather_controller.gd`: sistema climatico existente preservado.

A progressao de patentes atual e apenas uma base local de regras: ainda nao possui contas, salvamento persistente, validacao de resultados pelo servidor, leaderboard online ou interface de lobby. O multiplayer real precisa de infraestrutura de servidor antes de ser considerado funcional.

## Validacao
- Executar validacao de projeto e build Android em cada etapa.
- A compilacao automatica nao substitui o teste visual e de jogabilidade em aparelho real.
- Nao declarar uma funcionalidade pronta enquanto nao estiver conectada e testada no jogo.
