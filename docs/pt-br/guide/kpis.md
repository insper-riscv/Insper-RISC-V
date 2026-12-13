# Scripts de KPI

Os dois scripts rodam da raiz do repositório.

## 1. Como usar

```bash
# 1. Gerar os KPIs da versão atual
uv run --no-project python scripts/kpi_report.py \
  --quartus-dir src/simulation/internal-mem/quartus \
  --output docs/current_2026_1.json

# 2. Comparar com o baseline do grupo anterior
uv run --no-project python scripts/compare_kpis.py \
  --baseline docs/baseline_2025_2.json \
  --current  docs/current_2026_1.json
```

## 2. O que cada KPI mede

| KPI | Medida |
| :--- | :--- |
| 1 | Frequência do clock da CPU |
| 2 | Cobertura de testes cocotb, em porcentagem de testes passando |
| 3 | Instruções suportadas de RV32I e RV32M |

## 3. Arquivos

| Arquivo | Papel |
| :--- | :--- |
| `docs/baseline_2025_2.json` | Foto do grupo anterior, que não se edita |
| `docs/current_2026_1.json` | Gerado pelo `kpi_report.py` |
| `scripts/kpi_pipeline.json` | Exemplo de relatório no formato do `kpi_report.py` |

## 4. Embench IoT

O workflow `embench` compara o desempenho por ciclo de uma mudança na `main` com o da `main` anterior, usando os programas do Embench IoT nos perfis do Core, só em simulação. Ele roda depois do merge e também por disparo manual. O método, os limites e a reprodução estão em [AUTOMATION.md](../../../benchmarks/embench/AUTOMATION.md).

---

Copyright 2026 Insper. Licenciado sob a [Apache License, Version 2.0](../../../LICENSE).
