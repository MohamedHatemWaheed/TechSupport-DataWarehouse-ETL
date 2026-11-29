Lab 04 - SCD Type 1 and Type 2 (TechSupport_SSIS)

Before opening the project:
1. Open TechSupport_SSIS.slnx in Visual Studio.
2. In Project.params, set ServerName and DataRoot to the values on your machine.
3. DataRoot must end with a backslash and point to the data folder that contains batch_01_delta.

Packages:
- Lab04_SCD_Customer: main SCD Type 1 / Type 2 load for batch 1.
- Lab04_SCD_Wizard_Explore: exploration of the native SCD Wizard on a scratch table.

Other files:
- evidence.docx: evidence for the invariants, scenarios, rerun and Phase 5 results.
- Lab04_Comparison_Phase5_PartA_Wizard_vs_Manual (Word): comparison of the SCD Wizard and the manual build.
- Lab04_Phase4_Prove_Invariants_and_Evidence.sql: Phase 4 verification queries.
- Lab04_Phase5_PartA_Create_SCD_Scratch.sql: creates and resets the scratch table.
- Lab04_Phase5_PartA_Wizard_Observations.sql: queries used to observe the Wizard.

Not included in this submission:
- Lab 2 customer_stability_observations_dirty (to be completed later).