# Nova Cidade RP — Etapa 1: mapa residencial

Projeto refeito como uma base independente de mapa, usando este repositório por decisão do proprietário. A cena inicial agora é `scenes/residencial_novo.tscn`.

## Direção
- Godot 4, renderer Compatibility para Android.
- Escala real: 1 unidade = 1 metro.
- Primeira etapa limitada ao mapa, bairros, ruas e identidade visual.
- Bairro residencial inspirado no tipo de urbanização de jogos RP mobile, sem copiar mapas ou recursos proprietários.
- Casas com quintal, garagem, portão, janelas, muros, avenidas, calçadas, praça e postes.
- Geometria procedural simples para reduzir custo de renderização em celulares modestos.

## Limitações desta etapa
Esta é uma primeira base procedural de cenário, não um jogo completo. Ainda não inclui personagem, veículos, interiores, empregos, economia, multiplayer nem APK. A cena precisa ser aberta e testada no Godot 4 antes de qualquer declaração de compatibilidade ou compilação Android.

Os arquivos antigos permanecem no histórico do GitHub; a cena principal foi redirecionada para a nova base. Isso permite recuperar o estado anterior caso seja necessário, sem misturar seus sistemas com a nova etapa.
