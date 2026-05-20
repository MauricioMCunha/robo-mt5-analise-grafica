---
Título: Projeto - Robô MT5 - Análise Gráfica
data: 2026-03-03
tags: [projeto, trader, mt5, mql5, robô]
status: em-andamento
---

# Projeto - Robô MT5 - Análise Gráfica

## Objetivo

Criar, validar e evoluir um Expert Advisor (EA) em MQL5 para MetaTrader 5 com estratégia objetiva de análise gráfica, gestão de risco e processo de backtest.

## Estratégia base (v1)

- Direção: cruzamento de médias (`EMA 20` e `EMA 50`).
- Entrada: rompimento de máxima/mínima dos últimos `N` candles.
- Filtro: volatilidade mínima por `ATR`.
- Risco: stop por múltiplo de `ATR` e risco percentual por operação.

## Status técnico atual

- `v1.1` implementada no EA com:
  - cálculo de lote por risco percentual (`Risk_Per_Trade_Pct`);
  - bloqueio de novas entradas ao atingir perda diária máxima (`Max_Daily_Loss_Pct`).

## Estrutura

- `src/`: código fonte do EA.
- `docs/`: regras de estratégia e critérios de validação.
- `backtests/`: relatórios de teste e evidências.
- `setfiles/`: presets `.set` para Strategy Tester.
- `diario/`: registro de decisões, ajustes e resultados.

## Roadmap inicial

1. Implementar EA funcional (v1) com parâmetros editáveis.
2. Rodar backtests por ativo/timeframe.
3. Definir critérios mínimos (expectância, drawdown, fator lucro).
4. Ajustar estratégia e gerar v2.

## Próximos passos

1. Compilar `src/EA_EMA_Breakout_ATR.mq5` no MetaEditor.
2. Rodar primeiro backtest com histórico de 1 a 2 anos.
3. Registrar resultado em `diario/`.
