---
Título: Regras da Estratégia - EMA + Breakout + ATR
data: 2026-03-03
tags: [trader, mt5, estrategia, mql5]
status: em-andamento
---

# Regras da Estratégia - EMA + Breakout + ATR

## Premissas

- Estratégia de continuação de tendência.
- Regras totalmente objetivas para permitir automação.

## Entrada comprada

- `EMA(20) > EMA(50)`.
- Preço rompe a máxima dos últimos `N` candles.
- `ATR` acima de valor mínimo configurado.

## Entrada vendida

- `EMA(20) < EMA(50)`.
- Preço rompe a mínima dos últimos `N` candles.
- `ATR` acima de valor mínimo configurado.

## Saídas

- Stop Loss: `SL_ATR_Mult * ATR`.
- Take Profit: `TP_ATR_Mult * ATR`.
- Opcional (v2): trailing stop por ATR.

## Gestão de risco

- Risco por operação em `%` do saldo.
- Limite de operações simultâneas: 1 por símbolo.
- Limite diário de perdas por `%` do saldo do dia.

## Implementação atual (EA v1.1)

- Lote dinâmico por risco percentual (`Risk_Per_Trade_Pct`).
- Limite diário (`Max_Daily_Loss_Pct`) com base no PnL realizado do dia para o símbolo/magic do robô.

## Métricas mínimas para avançar de versão

- Profit Factor > 1.20.
- Drawdown máximo dentro do limite definido.
- Expectância positiva após custos.
