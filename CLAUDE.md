# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## プロジェクト概要

バフンウニ（*Hemicentrotus pulcherrimus*）48h胚のバルクRNA-seq（Macrogen、cad/contの2検体）を対象とした解析ワークフロー。Snakemakeで構成され、データ取得から細胞型デコンボリューションまでの6段階パイプラインを実装している。

## ワークフロー実行

6つのSnakefileを順番に実行する必要がある：

```bash
# ローカル実行（-j でスレッド数指定）
snakemake -s workflow/download.smk -j 4 --use-singularity
snakemake -s workflow/qc.smk -j 4 --use-singularity
snakemake -s workflow/index.smk -j 4 --use-singularity
snakemake -s workflow/quantification.smk -j 4 --use-singularity
snakemake -s workflow/summary.smk -j 4 --use-singularity
snakemake -s workflow/deconvolution.smk -j 4 --use-singularity \
  --singularity-args "-B /home/koki/urchin-workflow3,/home/koki/urchin-workflow7"
```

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
6. **deconvolution.smk** — omnideconvパッケージでセルタイプデコンボリューション実行、HTMLレポート生成

### deconvolution.smk の参照とワイルドカード

参照scRNA-seqはワイルドカード `{ref}` で切り替える（urchin-workflow7と同じ構成）：
- `cont48h` — urchin-workflow3 cont-48h参照（Neuronsは1細胞型、4手法×trim/raw）。`data/ref/cont48h/seurat_annotated.RData` は `data/seurat_annotated.RData` へのシンボリックリンク
- `integrated_n_min1` — urchin-workflow3n 72h統合オブジェクト（神経サブタイプ分割、全サブタイプ保持）。trim×3手法（dwls, bayesprism, scdc）
- `integrated_n_96h` — 同上 + cont-96hの希少神経サブタイプ細胞を追加
- `integrated_n_dapt` — 同上 + DAPT-72hの希少神経サブタイプ細胞を追加

**注意**: 新しい3参照は72h胚のscRNA-seq、バルクは48h胚なので発生段階がずれている。

出力は `output/hpbase/{ref}/{type}/` と `plot/hpbase/{ref}/{type}/` に配置される。

### ディレクトリ構成の規約

- `workflow/` — Snakefileの定義
- `src/` — シェルスクリプト（.sh）とRスクリプト（.R）。シェルスクリプトがSnakefileから呼ばれ、内部でRスクリプトをsourceする構成
- `data/` — 入力データと中間ファイル（gitignore対象）
- `data/ref/` — scRNA-seq参照ファイル（`{ref}/seurat_annotated.RData`）
- `output/` — 最終出力（gitignore対象）
- `output/deconvolution_all.csv` — 全結果の集約CSV（`src/collect.R` で生成）
- `plot/` — omnideconvのplotly HTMLレポート
- `report/` — まとめレポート（`deconvolution_48h.html`）

### Dockerコンテナ

- `docker://koki/urchin_workflow_bioconda:20220527` — 汎用バイオインフォツール（STAR, Salmon, Trimmomatic, FastQC等）
- `docker://koki/urchin_workflow_r:20220531` — R解析用（tximport, edgeR, DESeq2等）
- `docker://koki/omnideconv:20250110` — omnideconvデコンボリューション用
- `docker://quay.io/biocontainers/multiqc:1.12--pyhdfd78af_0` — MultiQC

### 主要Rスクリプトの役割

- `src/Functions.R` — サンプル名、カラースキーム、実験デザインの定義（全27サンプル、9条件×3レプリケート）
- `src/Functions2.R` — omnideconvの4手法（dwls, bayesprism, momf, scdc）のラッパー関数
- `src/bulk.R` — featureCountsからバルク発現行列を作成（カラム名自動取得、全サンプルで非ゼロの遺伝子のみ使用）
- `src/collect.R` — 全デコンボ結果を `output/deconvolution_all.csv` に集約。omnideconvコンテナ内で実行すること

### ワイルドカードの意味

- `{sample}` — シーケンスサンプルID
- `{ref}` — scRNA-seq参照（cont48h, integrated_n_min1, integrated_n_96h, integrated_n_dapt）
- `{type}` — `trim` または `raw`（トリミングの有無）
- `{db1}` — `hpbase`（ゲノムDB）
- `{db2}` — `hpbase` または `hpbase_nucl`（トランスクリプトームDB）
- `{method}` — デコンボリューション手法（dwls, bayesprism, momf, scdc）
