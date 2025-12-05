# Peaky Speech ABR Replication (MATLAB/EEGLAB)

This repository contains the preprocessing and analysis scripts for replicating the Auditory Brainstem Response (ABR) results from Polonenko & Maddox (2019/2021).

**Original Dataset:** [OpenNeuro ds005340](https://openneuro.org/datasets/ds005340)

## 🛠 Requirements
To run these scripts, you need:
* **MATLAB** (R2020b or later recommended)
* **EEGLAB** (v2021 or later)
* **ERPLAB Plugin** (v8.0 or later)
* **bva-io Plugin** (v1.74) - [Download Here](https://sccn.ucsd.edu/eeglab/plugins/bva-io1.74.zip)

## 📂 Project Structure
To use these scripts, place them directly inside the main dataset folder:

```text
/ds005340-download/          <-- Main Folder
├── sub-01/                  <-- Raw Subject Data
├── sub-02/
├── ...
├── derivatives/             <-- (Created by scripts)
│   ├── preprocessed/        <-- Output .set files
│   └── erps/                <-- Output .erp files
├── run_all_subjects.m       <-- Script 1: Preprocessing
├── create_individual_erps.m <-- Script 2: Subject Averaging
├── create_grand_average.m   <-- Script 3: Group Averaging
├── f0_bdf.txt               <-- Helper: Bin definitions
├── event_code_convert.txt   <-- Helper: Event codes
└── README.md