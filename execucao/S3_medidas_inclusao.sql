-- S3: medidas de inclusão nos registros DEMO v24 (executar depois do S0)
-- 1) busca em todos os arquivos anuais de cada ID DEMO
CREATE OR REPLACE TABLE governance.busca_inclusao_v24 AS
SELECT DISTINCT r.id
FROM raw.contratos r
JOIN governance.base_artigo_v24_congelada b ON r.id = b.id AND b.demo_v24_final
WHERE regexp_matches(
  lower(strip_accents(concat_ws(' | ', coalesce(r.objeto,''), coalesce(r.informacao_complementar,''), coalesce(r.fundamento_legal,'')))),
  'reservas? de (cargos|vagas|postos)|reservar \d+ ?%|vagas? (reservadas|destinadas)|cargos reservados|cotas? (de|para|racia|socia|legal|legais)|ac(ao|oes) afirmativas?|violencia (domestica|familiar)|maria da penha|11\.?430|12\.?516|9\.?450|egress[oa]s?\b.{0,40}(prisional|prisao)|sistema prisional|apenad[oa]s?|reeducand[oa]s?|sentenciad[oa]s?|presidiari[oa]s?|\bpres[oa]s? (em|do) regime|(contratacao|mao de obra|servicos).{0,40}(por|de) pessoas com deficiencia|lei.{0,12}8\.?213|reabilitad[oa]s? d[ae] previdencia|jove(m|ns) aprendi|menor(es)? aprendi|aprendizagem profissional|lei.{0,12}10\.?097|(mulheres|pessoas) (trans|em situacao|negras|pretas)|equidade');

-- 2) classificação preliminar por leitura assistida por IA (28/11/2026); os autores devem confirmar cada linha
CREATE OR REPLACE TABLE governance.classificacao_inclusao_v24 AS
SELECT * FROM (VALUES
 ('237716','1 Reserva de postos pactuada'),
 ('482080','2 Transcricao da norma'),
 ('270607','3 Nao inclusao declarada'),('281178','3 Nao inclusao declarada'),('289819','3 Nao inclusao declarada'),
 ('330846','3 Nao inclusao declarada'),('345033','3 Nao inclusao declarada'),('345055','3 Nao inclusao declarada'),('345073','3 Nao inclusao declarada'),
 ('29072','4a Trabalho de pessoas do sistema prisional'),('59197','4a Trabalho de pessoas do sistema prisional'),
 ('133544','4a Trabalho de pessoas do sistema prisional'),('157106','4a Trabalho de pessoas do sistema prisional'),
 ('190464','4a Trabalho de pessoas do sistema prisional'),('211232','4a Trabalho de pessoas do sistema prisional'),
 ('250017','4a Trabalho de pessoas do sistema prisional'),('595316','4a Trabalho de pessoas do sistema prisional'),
 ('99047','4b Trabalho de pessoas com deficiencia'),('129521','4b Trabalho de pessoas com deficiencia'),
 ('904004','5 Acordo de cooperacao (nao e contrato de mao de obra)'),('926705','5 Acordo de cooperacao (nao e contrato de mao de obra)')
) AS t(id, categoria);

-- 3) conferências: as duas diferenças devem ser zero
SELECT
 (SELECT count(*) FROM governance.busca_inclusao_v24) AS recuperados,
 (SELECT count(*) FROM (SELECT id FROM governance.busca_inclusao_v24 EXCEPT SELECT id FROM governance.classificacao_inclusao_v24)) AS sem_classificacao,
 (SELECT count(*) FROM (SELECT id FROM governance.classificacao_inclusao_v24 EXCEPT SELECT id FROM governance.busca_inclusao_v24)) AS classificado_nao_recuperado;

SELECT c.categoria, count(*) AS registros,
 count(*) FILTER (TRY_CAST(b.data_assinatura AS TIMESTAMP)::DATE BETWEEN DATE '2023-03-08' AND DATE '2026-07-09') AS desde_08_03_2023,
 round(100.0*count(*)/(SELECT count(*) FROM governance.base_artigo_v24_congelada WHERE demo_v24_final),3) AS pct_demo,
 string_agg(c.id, ', ' ORDER BY c.id::BIGINT) AS ids
FROM governance.classificacao_inclusao_v24 c
JOIN governance.base_artigo_v24_congelada b USING (id)
GROUP BY c.categoria ORDER BY c.categoria;
