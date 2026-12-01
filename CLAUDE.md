# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## プロジェクト概要

ウニ（sea urchin）のバルクRNA-seqデータを対象とした解析ワークフロー。Snakemakeで構成され、データ取得から細胞型デコンボリューションまでの6段階パイプラインを実装している。urchin-workflow3のscRNA-seqアノテーション結果（`seurat_annotated.RData`）に依存する。

## ワークフロー実行

6つのSmakefileを順番に実行する必要がある：

```bash
# ローカル実行（-j でスレッド数指定）
snakemake -s workflow/download.smk -j 4 --use-singularity
snakemake -s workflow/qc.smk -j 4 --use-singularity
snakemake -s workflow/index.smk -j 4 --use-singularity
snakemake -s workflow/quantification.smk -j 4 --use-singularity
snakemake -s workflow/summary.smk -j 4 --use-singularity
snakemake -s workflow/deconvolution.smk -j 4 --use-singularity
```

deconvolution.smkの実行前に、urchin-workflow3から `output/hpbase/cont-48h_stratified/seurat_annotated.RData` を `data/seurat_annotated.RData` にコピーする必要がある。

## 要件

- Snakemake >= 7.20.0
- Singularity（コンテナ実行用）

## アーキテクチャ

### パイプラインの流れ

1. **download.smk** — Macrogen社のシーケンスデータ（FASTQペアエンド）とHPBase参照配列を取得。サンプル情報は `data/sample_sheet.csv` に定義
2. **qc.smk** — Trimmomaticでアダプタートリミング、FastQCで品質チェック。trimとrawの両条件を処理
3. **index.smk** — STAR（ゲノムアラインメント用）とSalmon（トランスクリプトーム定量用）のインデックス作成。hpbaseとhpbase_nuclの2つのDB
4. **quantification.smk** — STARアラインメント→featureCounts（アラインメントベース）とSalmon（アラインメントフリー）の2系統で定量
5. **summary.smk** — MultiQC、マッピングレート集計、featureCounts統合、tximportによるSalmon結果統合
6. **deconvolution.smk** — omnideconvパッケージで4手法（dwls, bayesprism, momf, scdc）のセルタイプデコンボリューション実行、HTMLレポート生成

### ディレクトリ構成の規約

- `workflow/` — Snakefileの定義
- `src/` — シェルスクリプト（.sh）とRスクリプト（.R）。シェルスクリプトがSnakefileから呼ばれ、内部でRスクリプトをsourceする構成
- `data/` — 入力データと中間ファイル（gitignore対象）
- `output/` — 最終出力（gitignore対象）
- `plot/` — HTMLレポート出力先

### Dockerコンテナ

- `docker://koki/urchin_workflow_bioconda:20220527` — 汎用バイオインフォツール（STAR, Salmon, Trimmomatic, FastQC等）
- `docker://koki/urchin_workflow_r:20220531` — R解析用（tximport, edgeR, DESeq2等）
- `docker://koki/omnideconv:20250110` — omnideconvデコンボリューション用
- `docker://quay.io/biocontainers/multiqc:1.12--pyhdfd78af_0` — MultiQC

### 主要Rスクリプトの役割

- `src/Functions.R` — サンプル名、カラースキーム、実験デザインの定義（全27サンプル、9条件×3レプリケート）
- `src/Functions2.R` — omnideconvの4手法（dwls, bayesprism, momf, scdc）のラッパー関数
- `src/omnideconv_celltype.R` / `src/omnideconv_cluster.R` — セルタイプ/クラスターレベルのデコンボリューション実行

### ワイルドカードの意味

- `{sample}` — シーケンスサンプルID
- `{type}` — `trim` または `raw`（トリミングの有無）
- `{db1}` — `hpbase`（ゲノムDB）
- `{db2}` — `hpbase` または `hpbase_nucl`（トランスクリプトームDB）
- `{method}` — デコンボリューション手法（dwls, bayesprism, momf, scdc）
