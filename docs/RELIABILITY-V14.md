# V14 — Reliability & Studio Transactions

Base: Classic V13. Preserva Source e Renamed, menu de contexto, geometria das setas e interface clássica. Não há acesso a scripts privados ou substituição de código em execução.

- Editor: Undo/Redo de edições salvas, histórico por documento limitado a 24 snapshots e 2 MB por pilha. Mudanças de documento invalidam cache de renomeação. Comandos no menu Editor. Não substitui o undo por tecla do editor nativo.
- Studio: abra um script através do plugin, use Edit para criar rascunho, Apply para salvar e menu `Editor: apply saved draft to original (Studio edit mode)` para gravar explicitamente no projeto. Exige Studio fora do playtest; se o texto original mudou, recusa sobrescrever. Não publica, não executa o texto, e não é hot reload. Use Script Analysis do Studio antes de testar. API real não foi testada aqui; transação testada com adaptador falso.
- Renamer: tabela de sugestões adicionais de métodos e bibliotecas como ScreenPointToRay, WorldToScreenPoint e GenerateGUID; prioridade baixa para preservar sugestões antigas. Continua heurístico, com recusas conservadoras em tipos/escopos ambíguos. Exemplo verificado com bytecode O0/O1/O2.
- Offline CFG: regiões cíclicas alcançáveis por componentes fortemente conexos (Kosaraju iterativo). Não transforma loops complexos em código-fonte. Continua aceitando bytecode oficial explicitamente fornecido, dentro dos limites existentes.
- Trace Lab: mediana, média, p10/p90 e desvio padrão das durações fornecidas. Relatório de tempos observados não prova temporizador interno. Aprendizado continua sobre estados explícitos, sem observação automática de terceiros.
- Local Scene (Studio cliente): `rotate Nome rx ry rz`, `material Nome Glass`, `transparency Nome 0.5`, `reflectance Nome 0.2`. Materiais suportados: Plastic, SmoothPlastic, Wood, Concrete, Glass, Neon, Metal, Slate, Grass. Validação antes de aplicar; sem código arbitrário ou interação com o servidor. Continua limitado a 200 objetos locais não colidíveis.
- Output: recupera até 120 mensagens locais do Studio via GetLogHistory, depois acompanha MessageOut. Parser aceita arquivo:linha:coluna: e formato de runtime. Não é captura de logs privados de servidor.
- Explorer: indicador de truncamento de varredura mesmo quando o limite foi atingido durante a fila. Editor: evita cortar codepoints UTF-8 válidos na prévia de linhas longas. Config Version corrigido para 14.0.0.

## Referências
- https://create.roblox.com/docs/reference/engine/classes/ScriptEditorService
- https://create.roblox.com/docs/reference/engine/classes/LogService
- https://luau.org/lint/
- https://luau.org/typecheck/
- https://github.com/luau-lang/luau

## Testes e limites
Rode `python tools/test_v8.py --luau /caminho/luau --compiler /caminho/luau-compile`. Testes de lógica e compilação não comprovam renderização, performance ou compatibilidade com Android, Delta ou Studio. Não foi implementada descompilação completa de closures, loops e código privado, nem hot reload de scripts arbitrários. Notas 10/10 não são justificadas sem testes reais.
