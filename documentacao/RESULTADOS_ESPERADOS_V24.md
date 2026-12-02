# Resultados de controle esperados

## S00 e S0
- Linhas brutas: **980.614**. Sem ID: **97**. Com ID: **980.517**. Repetidas removidas: **267.935**.
- Deduplicados: **712.582**. IDs não numéricos: **545**. Sem objeto: **26**. Objetos recuperados: **15**.
- Universo final: **712.011**. DEMO v24: **16.899**. Não DEMO: **695.112**. Correções de qualidade: **16**.
- CFA/CRA no registro canônico: **0**. (O S0 registra 4 ações afirmativas; substituídas pelo S3.)

## S1 — verificação assistida de setembro (não é validação independente)
- Amostra 300; avaliáveis 293; inconclusivos 7.
- TP=132, FP=16, FN=26, TN=119.
- Precisão 89,189% (IC95% Wilson 83,160–93,235). NPV 82,069% (75,023–87,459), restrito à amostra.

## S1A — sorteio de setembro
- 300 sorteados; 300 coincidem com a amostra (DuckDB 1.5.5; hash() pode variar entre versões).

## S1C — sem os 13 casos também usados no desenvolvimento
- TP=126, FP=15, FN=26, TN=113. Precisão 89,362%; NPV 81,295%.

## S2 — séries com valores como registrados
- Sem data: 45. Série 2021–2026: 14.116. Última assinatura: 09/07/2026.

## S3 — medidas de inclusão
- Recuperados 21; sem classificação 0; classificados não recuperados 0.
- Reserva pactuada 1; transcrição 1; não inclusão declarada 7; sistema prisional 8; pessoas com deficiência 2; acordos 2.
- Assinados desde 30/03/2023: 15 dos 21. DEMO desde 30/03/2023: 8.886; desde 18/06/2025: 2.672.

## S4 — valores
- Linhas revisadas: **71**, divergências com o snapshot: **0**. Categorias: A=9, B=7, C=32, D=23.

Valor inicial real, R$ bilhões de agosto de 2026:

| Ano | n DEMO | S0 registrado | S1 corrigido | S2 sem C | Mediana S1 (R$ mil) | Top 10 S1 (%) |
|---|---:|---:|---:|---:|---:|---:|
| 2021 | 2.029 | 3,968 | 3,808 | 3,596 | 432,4 | 21,2 |
| 2022 | 2.646 | 4,155 | 4,144 | 4,132 | 378,4 | 15,5 |
| 2023 | 2.647 | 6,408 | 5,183 | 5,122 | 452,0 | 14,4 |
| 2024 | 2.788 | 10,071 | 10,017 | 9,975 | 599,1 | 28,6 |
| 2025 | 2.450 | 8,899 | 8,633 | 8,563 | 778,1 | 16,3 |
| 2026* | 1.556 | 4,993 | 4,993 | 4,991 | 607,8 | 26,0 |

## S4B — cenários A, B e C (R$ bilhões de agosto de 2026)

| Ano | A originais | B 9 documentais | C 16 (principal) |
|---|---:|---:|---:|
| 2021 | 3,968 | 3,887 | 3,808 |
| 2022 | 4,155 | 4,144 | 4,144 |
| 2023 | 6,408 | 5,447 | 5,183 |
| 2024 | 10,071 | 10,071 | 10,017 |
| 2025 | 8,899 | 8,899 | 8,633 |
| 2026* | 4,993 | 4,993 | 4,993 |
| 2021–2026 | 38,495 | 37,441 | 36,778 |

- Maior total anual em 2024 e alta contínua 2021–2024 nos três, também na regra alternativa.
- Maior participação dos dez maiores: 2023 em A; 2024 em B e C.

## S5 — números do texto
- Sem ID 97; IDs distintos 712.582; sem data 45, dos quais 17 com data válida em outro arquivo.
- DEMO de 30/03/2023 a 09/07/2026: 8.886; de 18/06/2025 a 09/07/2026: 2.672.
- Triagem de valores: 734 e 832. Dois maiores no valor_global de 2022: 94,1%.

## Sensibilidade à deduplicação (arquivo mais antigo)
- DEMO: 16.902. Contagens 2021–2026: 2.043, 2.642, 2.646, 2.785, 2.446, 1.556.
- Totais registrados: 4,136; 4,161; 6,285; 10,012; 8,948; 4,993.
- Equivalente anual: 3,931; 6,268; 5,250; 13,499; **38,504**; 7,405.

## Sensibilidade à grafia (acentos, hífen e espaços)
- DEMO: 17.575; entram 685 e saem 9 em relação a 16.899.

\* 2026 é parcial.
