# Exp++ Classic V18

Inspetor modular de projetos Roblox próprios e analisador offline de fontes e bytecode Luau fornecidos. Interface clássica da V9 preservada. Não requer elevação de identidade; não acessa dados exclusivos do servidor. O adaptador nativo opcional preexistente permanece restrito a experiências pessoalmente próprias e não foi testado neste ambiente.

## Termux

Extraia o ZIP no diretório home (pasta ExpPlusPlus). `python tools/build_luau.py` gera `dist/MiniDex.lua`. Se a pasta já é um repositório, use `git add .`, `git commit -m "Exp++ V18"` e `git push origin main`. Se não, inicialize e conecte a um repositório seu antes de publicar.

## Ferramentas novas

- CFG: grafo de blocos de bytecode oficial fornecido em HEX, com destinos, predecessores, sucessores, junções e blocos inalcançáveis. A reconstrução de fonte continua limitada a um subconjunto linear; grafos não são código-fonte recuperado.
- Rename: sugestões adicionais, relatório de linha e referências e proteção conservadora existente. Validação sintática não prova equivalência semântica. O verificador offline compara bytecode sem depuração em O0/O1/O2 para os exemplos testados.
- Metrics: contagens lexicais de fonte, não análise semântica completa.
- Behavior: cole a especificação JSON de `examples_v10/behavior.json` em um documento Edit, depois toque Behavior na barra de ferramentas horizontal. Valida estados e transições declarados manualmente; não coleta eventos de jogos, não recupera código do servidor. O módulo também simula uma sequência de eventos fornecida manualmente.
- Explorer: atualização automática opcional (menu Toggle live Explorer refresh), com debounce de 1,5s. Desativada inicialmente. Não detecta todas as mudanças de nomes sem nova varredura.
- Editor: altura de linhas acompanha zoom. Interface clássica da V9 preservada.

## Teste

Com os executáveis oficiais `luau` e `luau-compile` disponíveis, rode `python tools/test_v8.py` (nome histórico do runner) ou passe `--luau /path/luau --compiler /path/luau-compile`. Os testes não executam o Roblox nem simulam o renderizador Android. Confira `docs/TEST-RESULTS-V10.txt`.

## Limites

Não há garantia de equivalência em todo código, acesso a scripts do servidor, suporte universal a bytecode, compatibilidade com qualquer executor ou ausência de crashes nativos. Propriedades no celular continuam somente leitura. Não há elevação de Identity 8. Consulte as licenças e referências na pasta docs.

## V11
See [Script Intelligence](docs/INTELLIGENCE-V11.md) and [test report](docs/TEST-RESULTS-V11.txt).

## V12
See [Trace Lab V12](docs/TRACE-LAB-V12.md) for the current update, disclosure triangle fix, Studio test helper and validation instructions.

## V13 — Editor & Local Scene
Veja [Editor & Local Scene](docs/EDITOR-LOCAL-SCENE-V13.md). Source e Renamed são as duas visualizações; Edit salva rascunhos, não substitui scripts em execução. O novo Local Scene (com Undo) e Output são exclusivos de testes no Studio. O menu de contexto abre com toque longo ou clique direito.

## V14 — Reliability & Studio Transactions
Veja [novidades e limites](docs/RELIABILITY-V14.md) e [resultados](docs/TEST-RESULTS-V14.txt).

## V15 — Navigation & Validation
See [changes and limitations](docs/NAVIGATION-V15.md), [test results](docs/TEST-RESULTS-V15.txt) and `examples_v15/`. Use `name:"Light Source" class:*light !path:old` in Explorer. ScriptViewer Find now supports Prev/Next and counts. `python tools/check_source.py path/to/file.luau --compiler /path/to/luau-compile` validates syntax offline without executing the file. The optional `--analyzer` requires the official analyzer separately.

## V17 — Reference line audit
See [audit and limitations](docs/AUDIT-V17.md), [line inventory](docs/REFERENCE-LINES-V17.json), and [tests](docs/TEST-RESULTS-V17.txt).

## V18 — Editor reliability
See [audit](docs/AUDIT-V18.md) and [test results](docs/TEST-RESULTS-V18.txt).
