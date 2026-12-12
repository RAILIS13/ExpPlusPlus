# Exp++ Classic V13 — Editor & Local Scene

## ScriptViewer

- Source e Renamed são as únicas visualizações. Renamed calcula e guarda o resultado por versão da fonte; Source não é substituído por Rename.
- Edit cria uma cópia de rascunho quando a origem é uma instância; Apply salva texto em memória. Cancel descarta alterações ainda não aplicadas. Trocar de documento, voltar ao Explorer ou esconder o painel salva o rascunho, não executa código. Fechar o documento descarta o rascunho da sessão.
- Análises HEX, CFG, opcodes, métricas, comportamento, relatório Rename, zoom, funções e seleção de texto estão no menu de comandos. Relatórios abrem em documentos independentes.
- No plugin em modo de edição, Editor: open original in native Studio editor abre o script selecionado pela API oficial. Use o editor nativo para modificar e rode Play para testar. Não há hot patch, execução de texto arbitrário em clientes publicados ou alteração de scripts de terceiros.

## Testar o laboratório local

1. Abra uma experiência própria de teste no Roblox Studio.
2. Crie um LocalScript em StarterPlayer > StarterPlayerScripts e cole o conteúdo integral de `dist/MiniDex.lua` nele. Não precisa de executor externo.
3. Inicie Play; no menu do Exp++ escolha Local Scene / Output (Studio client).
4. Use o exemplo incluso ou modifique as linhas. Apply atualiza a cena; Apply & close atualiza e retorna. Undo restaura até 20 aplicações anteriores. Clear scene remove apenas os objetos criados por essa instância do laboratório. X apenas esconde o painel. Nada é publicado.
5. Comandos suportados: `part|sphere|wedge nome x y z sx sy sz r g b`, `move nome x y z`, `resize nome sx sy sz`, `color nome r g b`, `delete nome`, `print mensagem`. Comentários começam por `--`. A linguagem declarativa não é Luau executável. Objetos são ancorados e não colidem. Limites: 300 linhas, 200 criações, 32.000 bytes, coordenadas de -2048 a 2048, dimensões de 0,1 a 128, cores inteiras 0 a 255. Um erro preserva a cena anterior; o Output informa a linha. Clique na mensagem para tentar navegar até a linha no editor de comandos.
6. Output (Studio logs) é uma janela separada com registros recebidos enquanto a janela existe, filtro Errors e Clear local. Clicar em uma entrada com caminho e linha reconhecidos navega quando o script correspondente está aberto. Não é um analisador estático universal. A checagem de sintaxe dos rascunhos usa o compilador somente quando disponível, sem executar o texto.
7. Para um exemplo real de minijogo escrito em Luau, use `examples_v13/LocalGame.client.luau` como outro LocalScript em StarterPlayerScripts, em uma experiência própria de teste. Ele cria oito orbes colecionáveis e HUD local. Os scripts e as telas precisam de teste no Studio; a compilação não prova seu funcionamento no motor gráfico.

## Menu de contexto

Segure uma linha do Explorer no celular ou clique com o botão direito no PC. O menu oferece abrir script, Properties, expandir/recolher, favoritos, caminho completo e atualizar. O menu é limitado ao espaço disponível e fecha ao tocar fora. A proteção de linhas recicladas usa o objeto que iniciou o toque. Não testado visualmente no Android.

## Referências estudadas

- https://create.roblox.com/docs/reference/engine/classes/GuiObject — TouchLongPress e InputBegan
- https://create.roblox.com/docs/reference/engine/classes/ScriptEditorService — edição oficial, plugin security
- https://create.roblox.com/docs/reference/engine/classes/Script/Source — propriedade protegida
- https://create.roblox.com/docs/reference/engine/classes/LogService — MessageOut
- https://create.roblox.com/docs/studio/output — Output
- https://create.roblox.com/docs/projects/client-server — replicação e separação cliente-servidor
- https://create.roblox.com/docs/studio/testing-modes — modos de teste

## Validação

`python tools/test_v8.py --luau /path/to/luau --compiler /path/to/luau-compile`
Compilador oficial, testes puros e fábrica simulada. Sem teste gráfico Roblox/Delta/Android. Não há garantia de equivalência universal do renomeador ou descompilador; as funcionalidades V12 anteriores permanecem com suas limitações documentadas.
