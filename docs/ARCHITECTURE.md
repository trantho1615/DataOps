# Architecture

```mermaid
%%{init: {
  "theme": "base",
  "themeVariables": {
    "darkMode": true,
    "background": "#1e1e1e",
    "fontFamily": "Arial, Helvetica, sans-serif",
    "fontSize": "15px",
    "textColor": "#e5e7eb",
    "titleColor": "#e5e7eb",
    "lineColor": "#9ca3af",
    "edgeLabelBackground": "#111111",
    "clusterBkg": "#2b2b2b",
    "clusterBorder": "#555555"
  },
  "flowchart": { "curve": "basis", "nodeSpacing": 22, "rankSpacing": 60, "padding": 18, "wrappingWidth": 260 }
}}%%
flowchart LR

  %% ========== ORCHESTRATION ==========
  subgraph ORCH["⚙️ Orchestration & CI/CD"]
    direction TB
    AF{{"⏰ Airflow<br/>dbt_transform · daily 02:00"}}
    GH{{"🚀 GitHub Actions<br/>CI/CD · ephemeral SQL Server"}}
    DBT[["🛠️ dbt container"]]
    AF -. docker exec .-> DBT
    GH -. run tests .-> DBT
  end

  %% ========== SOURCE ==========
  subgraph SRC["🗄️ SOURCE · AdventureWorks2014"]
    direction TB
    S1[("Sales.SalesOrderHeader")]
    S2[("Sales.SalesOrderDetail")]
    S3[("Sales.Customer")]
    S4[("Person.Person")]
    S5[("Production.Product")]
    S6[("Production.ProductSubcategory")]
    S7[("Production.ProductCategory")]
  end

  %% ========== MEDALLION (built by dbt) ==========
  subgraph DW["Data Warehouse · dbt models"]
    direction LR
    subgraph B["🥉 BRONZE · views"]
      direction TB
      B1(["brnz_sales_orders"])
      B2(["brnz_customers"])
      B3(["brnz_products"])
      B4(["brnz_product_categories"])
    end
    subgraph SV["🥈 SILVER · tables"]
      direction TB
      V1["slvr_sales_orders"]
      V2["slvr_customers"]
      V3["slvr_products"]
    end
    subgraph G["🥇 GOLD · marts"]
      direction TB
      G1[/"gld_sales_summary"/]
      G2[/"gld_customer_metrics"/]
      G3[/"gld_product_performance"/]
    end
  end

  %% ---------- Data flow ----------
  S1 & S2 --> B1
  S3 & S4 --> B2
  S5 & S6 --> B3
  S7 --> B4

  B1 & B3 --> V1
  B2 --> V2
  B3 & B4 --> V3

  V1 --> G1
  V1 & V2 --> G2
  V1 & V3 --> G3

  %% ---------- dbt builds the whole warehouse ----------
  DBT == "dbt run / dbt test" ==> DW

  %% ---------- Styles ----------
  classDef src    fill:#e0f2fe,stroke:#0284c7,stroke-width:1.5px,color:#0c4a6e
  classDef bronze fill:#fbe7d3,stroke:#b4651e,stroke-width:1.5px,color:#5c2d0a
  classDef silver fill:#eef1f5,stroke:#7c8798,stroke-width:1.5px,color:#1f2937
  classDef gold   fill:#fff4c2,stroke:#c99700,stroke-width:2px,color:#5a4300,font-weight:bold
  classDef orch   fill:#ede9fe,stroke:#7c3aed,stroke-width:1.5px,color:#3b0764
  classDef dbt    fill:#ff694a,stroke:#c2410c,stroke-width:2px,color:#ffffff,font-weight:bold

  class S1,S2,S3,S4,S5,S6,S7 src
  class B1,B2,B3,B4 bronze
  class V1,V2,V3 silver
  class G1,G2,G3 gold
  class AF,GH orch
  class DBT dbt

  style SRC  fill:#262a30,stroke:#38bdf8,stroke-width:1px,color:#e5e7eb
  style DW   fill:#1e1e1e,stroke:#ff694a,stroke-width:1.5px,stroke-dasharray:6 4,color:#fdba74
  style B    fill:#2b2b2b,stroke:#b4783f,stroke-width:1px,color:#e5e7eb
  style SV   fill:#2f2f2f,stroke:#9ca3af,stroke-width:1px,color:#e5e7eb
  style G    fill:#2d2b24,stroke:#c9a227,stroke-width:1px,color:#e5e7eb
  style ORCH fill:#2b2b2b,stroke:#a78bfa,stroke-width:1px,stroke-dasharray:5 4,color:#e5e7eb

  %% Edge index: 0-1 = Airflow/GitHub -> dbt, 2-18 = data flow, 19 = dbt -> warehouse
  linkStyle 0,1 stroke:#a78bfa,stroke-width:1.5px
  linkStyle 2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18 stroke:#9ca3af,stroke-width:1.5px
  linkStyle 19 stroke:#ff694a,stroke-width:2.5px
```

## Components
| Component | Role |
|---|---|
| SQL Server 2019 | Source data (AdventureWorks2014) and the Bronze/Silver/Gold schemas built by dbt |
| dbt container | Transformations and tests (dbt-core 1.12, dbt-sqlserver) |
| Airflow + PostgreSQL | Orchestration (`dbt_transform`, daily 02:00); PostgreSQL stores Airflow metadata only |
| GitHub Actions | CI on pull requests, deployments to development/production with automatic rollback |

## Data flow
Every arrow matches a `source()` or `ref()` call in the code: 7 source tables → 4 Bronze views → 3 Silver tables → 3 Gold marts. The dbt docs lineage graph shows the same flow.

| Target | Schemas |
|---|---|
| `test` (CI) | `analytics_test_bronze`, `analytics_test_silver`, `analytics_test_gold` |
| `dev` | `analytics_dev_bronze`, `analytics_dev_silver`, `analytics_dev_gold` |
| `prod` | `analytics_prod_bronze`, `analytics_prod_silver`, `analytics_prod_gold` |

The diagram source is `pipeline-diagram-dark.mmd`; `architecture.png` is its PNG export from https://mermaid.live.
