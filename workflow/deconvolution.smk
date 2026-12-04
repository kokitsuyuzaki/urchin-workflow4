import pandas as pd
from snakemake.utils import min_version

#################################
# Setting
#################################
min_version("7.20.0")

URCHIN_SAMPLES, = glob_wildcards('data/{sample}_1.fastq.gz')
TYPES = ['trim', 'raw']
DBS1 = ['hpbase']
OMNIDECONV_METHODS = ['dwls', 'bayesprism', 'momf', 'scdc']

# scRNA-seq references
#   cont48h             : urchin-workflow3 cont-48h (original, Neurons as one type)
#   integrated_n_min1   : urchin-workflow3n cont-72h, neuron subtypes, no cell-type removal
#   integrated_n_96h    : + cont-96h cells of rare neuron subtypes
#   integrated_n_dapt   : + DAPT-72h cells of rare neuron subtypes
REFS = ['cont48h', 'integrated_n_min1', 'integrated_n_96h', 'integrated_n_dapt']

# cont48h: trim/raw x 4 methods (original); new refs: trim x 3 methods (no MOMF)
TARGETS = [(r, t, m) for r in ['cont48h']
    for t in TYPES for m in OMNIDECONV_METHODS] + \
    [(r, 'trim', m) for r in ['integrated_n_min1', 'integrated_n_96h', 'integrated_n_dapt']
    for m in ['dwls', 'bayesprism', 'scdc']]

wildcard_constraints:
    ref='|'.join(REFS),
    type='trim|raw'

rule all:
    input:
        ['plot/{db1}/{ref}/{type}/{method}_{level}.html'.format(
            db1=d, ref=r, type=t, method=m, level=l)
            for d in DBS1 for (r, t, m) in TARGETS for l in ['celltype', 'cluster']]

rule bulk:
    input:
        'data/hpbase/HpulGenome_v1_annot.xlsx',
        'output/FeatureCounts_{db1}_{type}.txt'
    output:
        'data/{db1}/{type}/bulk.csv'
    resources:
        mem_mb=1000000
    container:
        'docker://koki/urchin_workflow_r:20220531'
    benchmark:
        'benchmarks/bulk_{db1}_{type}.txt'
    log:
        'logs/bulk_{db1}_{type}.log'
    shell:
        'src/bulk.sh {input} {output} >& {log}'

rule omnideconv_celltype:
    input:
        'data/ref/{ref}/seurat_annotated.RData',
        'data/{db1}/{type}/bulk.csv'
    output:
        'output/{db1}/{ref}/{type}/{method}_celltype.RData'
    resources:
        mem_mb=1000000
    container:
        'docker://koki/omnideconv:20250110'
    benchmark:
        'benchmarks/omnideconv_celltype_{db1}_{ref}_{type}_{method}.txt'
    log:
        'logs/omnideconv_celltype_{db1}_{ref}_{type}_{method}.log'
    shell:
        'src/omnideconv_celltype.sh {input} {output} {wildcards.method} >& {log}'

rule omnideconv_cluster:
    input:
        'data/ref/{ref}/seurat_annotated.RData',
        'output/{db1}/{ref}/{type}/{method}_celltype.RData'
    output:
        'output/{db1}/{ref}/{type}/{method}_cluster.RData'
    resources:
        mem_mb=1000000
    container:
        'docker://koki/omnideconv:20250110'
    benchmark:
        'benchmarks/omnideconv_cluster_{db1}_{ref}_{type}_{method}.txt'
    log:
        'logs/omnideconv_cluster_{db1}_{ref}_{type}_{method}.log'
    shell:
        'src/omnideconv_cluster.sh {input} {output} {wildcards.method} >& {log}'

rule report_celltype:
    input:
        'output/{db1}/{ref}/{type}/{method}_celltype.RData'
    output:
        'plot/{db1}/{ref}/{type}/{method}_celltype.html'
    resources:
        mem_mb=1000000
    container:
        'docker://koki/omnideconv:20250110'
    benchmark:
        'benchmarks/report_celltype_{db1}_{ref}_{type}_{method}.txt'
    log:
        'logs/report_celltype_{db1}_{ref}_{type}_{method}.log'
    shell:
        'src/report.sh {input} {output} {wildcards.method} >& {log}'

rule report_cluster:
    input:
        'output/{db1}/{ref}/{type}/{method}_cluster.RData'
    output:
        'plot/{db1}/{ref}/{type}/{method}_cluster.html'
    resources:
        mem_mb=1000000
    container:
        'docker://koki/omnideconv:20250110'
    benchmark:
        'benchmarks/report_cluster_{db1}_{ref}_{type}_{method}.txt'
    log:
        'logs/report_cluster_{db1}_{ref}_{type}_{method}.log'
    shell:
        'src/report.sh {input} {output} {wildcards.method} >& {log}'
