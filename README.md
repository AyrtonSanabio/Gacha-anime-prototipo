# Gacha - Cliente Prototipo

Cliente local em Cocos2d-x 3.5 + Lua. O projeto usa uma arquitetura incremental:
modulos novos seguem contratos claros, enquanto adaptadores preservam o save e
as telas legadas durante a migracao.

## Comece aqui

- Regras do projeto: `REGRAS_DO_PROJETO.md`
- Protocolo entre assistentes: `docs/PROTOCOLO_ASSISTENTES.md`
- Arquitetura canonica: `docs/ARCHITECTURE.md`
- Indice da documentacao: `docs/INDEX.md`
- Sistema de personagens: `docs/CHARACTER_SYSTEM.md`

## Comandos

```powershell
# Validacao estatica e testes de logica. Nao abre o simulador.
python tools/validate_game.py

# Execucao manual do cliente.
.\run.bat
```

Nao execute baterias automaticas do simulador sem autorizacao explicita. O
validador estatico e a primeira prova obrigatoria para qualquer mudanca.
