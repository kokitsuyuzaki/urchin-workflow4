# urchin-workflow4
This workflow consists of 6 workflows as follows:

- **workflow/download.smk**: Data downloading

![](https://github.com/kokitsuyuzaki/urchin-workflow4/blob/main/plot/download.png?raw=true)

- **workflow/qc.smk**: Deta quality check

![](https://github.com/kokitsuyuzaki/urchin-workflow4/blob/main/plot/qc.png?raw=true)

- **workflow/index.smk**: Indexing of genome and transcriptome sequences

![](https://github.com/kokitsuyuzaki/urchin-workflow4/blob/main/plot/index.png?raw=true)

- **workflow/quantification.smk**: Alignment-based/free quantification

![](https://github.com/kokitsuyuzaki/urchin-workflow4/blob/main/plot/quantification.png?raw=true)

- **workflow/summary.smk**: Summary of the data analysis

![](https://github.com/kokitsuyuzaki/urchin-workflow4/blob/main/plot/summary.png?raw=true)

- **workflow/deconvolution.smk**: Cell-type Deconvolution

![](https://github.com/kokitsuyuzaki/urchin-workflow4/blob/main/plot/deconvolution.png?raw=true)

### scRNA-seq References for Deconvolution

The deconvolution workflow uses a `{ref}` wildcard to switch between scRNA-seq references:

| ref | Description | Methods | Types |
|-----|-------------|---------|-------|
| `cont48h` | urchin-workflow3 cont-48h (Neurons as one type) | dwls, bayesprism, momf, scdc | trim, raw |
| `integrated_n_min1` | urchin-workflow3n 72h integrated, neuron subtypes, no cell-type removal | dwls, bayesprism, scdc | trim |
| `integrated_n_96h` | + cont-96h cells of rare neuron subtypes | dwls, bayesprism, scdc | trim |
| `integrated_n_dapt` | + DAPT-72h cells of rare neuron subtypes | dwls, bayesprism, scdc | trim |

**Note**: The three neuron-subtype references use 72h embryo scRNA-seq cells, while the bulk RNA-seq is from 48h embryos. This developmental stage mismatch should be considered when interpreting results.

## Requirements
- Bash: GNU bash, version 4.2.46(1)-release (x86_64-redhat-linux-gnu)
- Snakemake: 7.20.0
- Singularity: 3.9.2

## How to reproduce this workflow
### In Local Machine

```
snakemake -s workflow/download.smk -j 4 --use-singularity
snakemake -s workflow/qc.smk -j 4 --use-singularity
snakemake -s workflow/index.smk -j 4 --use-singularity
snakemake -s workflow/quantification.smk -j 4 --use-singularity
snakemake -s workflow/summary.smk -j 4 --use-singularity
# Copy scRNA-seq references to data/ref/{ref}/seurat_annotated.RData
# (cont48h from urchin-workflow3, others from urchin-workflow7)
snakemake -s workflow/deconvolution.smk -j 4 --use-singularity \
  --singularity-args "-B /home/koki/urchin-workflow3,/home/koki/urchin-workflow7"
```

### In Open Grid Engine

```
snakemake -s workflow/download.smk -j 32 --cluster qsub --latency-wait 600 --use-singularity
snakemake -s workflow/qc.smk -j 32 --cluster qsub --latency-wait 600 --use-singularity
snakemake -s workflow/index.smk -j 32 --cluster qsub --latency-wait 600 --use-singularity
snakemake -s workflow/quantification.smk -j 32 --cluster qsub --latency-wait 600 --use-singularity
snakemake -s workflow/summary.smk -j 32 --cluster qsub --latency-wait 600 --use-singularity
snakemake -s workflow/deconvolution.smk -j 32 --cluster qsub --latency-wait 600 --use-singularity \
  --singularity-args "-B /home/koki/urchin-workflow3,/home/koki/urchin-workflow7"
```

### In Slurm

```
snakemake -s workflow/download.smk -j 32 --cluster sbatch --latency-wait 600 --use-singularity
snakemake -s workflow/qc.smk -j 32 --cluster sbatch --latency-wait 600 --use-singularity
snakemake -s workflow/index.smk -j 32 --cluster sbatch --latency-wait 600 --use-singularity
snakemake -s workflow/quantification.smk -j 32 --cluster sbatch --latency-wait 600 --use-singularity
snakemake -s workflow/summary.smk -j 32 --cluster sbatch --latency-wait 600 --use-singularity
snakemake -s workflow/deconvolution.smk -j 32 --cluster sbatch --latency-wait 600 --use-singularity \
  --singularity-args "-B /home/koki/urchin-workflow3,/home/koki/urchin-workflow7"
```

## License
Copyright (c) 2024 Koki Tsuyuzaki released under the [Artistic License 2.0](http://www.perlfoundation.org/artistic_license_2_0).

## Authors
- Koki Tsuyuzaki
- Shunsuke Yaguchi