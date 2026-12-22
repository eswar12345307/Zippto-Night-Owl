# Zippto Night Owl

Restore the night fee and test fewer open stores in Gurugram and Hyderabad. The waiver increased orders by 14.86% but lowered eight-week night contribution per assigned user by INR 12.48 before store costs.

[Decision memo](Night-Owl.pdf) · [Answers with queries](answers.csv) · [SQLite analysis](analysis.sql)

## Reproduce

Extract the [v1.1 archive](https://d2ufls9ug2ki79.cloudfront.net/uploaded/1797833337810-zippto_night_owl_v1.1.zip) outside this repository. Use Python 3.12 or newer from the repository root.

    python build.py path/to/extracted/folder
    python -m pip install -r requirements.txt
    python -m streamlit run app.py

The first command uses only the standard library. It imports the CSV files and cost JSON into SQLite, runs the shared setup followed by each numbered query, and writes answers.csv, results.json and dashboard.html. Open the HTML directly for offline use. The memo describes the original release. To deploy on Streamlit Community Cloud use main, app.py and Python 3.12. Only aggregates are needed at runtime.

## Audit notes

Repeated IDs differed only in city spelling or timestamp representation. Keep one copy per ID before excluding tests and cancellations. Use the store dimension for city. Convert Z to IST and leave local timestamps unchanged. Attribute each -R record to the purchase date. Rank cities by gross merchandise value less refund amounts. Count on-time deliveries at or below promise.

Night is [00:00,04:00) IST. Sum the full enabled-store calendar cost once per city before dividing by delivered orders. The cost sheet uses gross GMV less discounts as its goods base. The memo also tests reducing this base by refunds. Break-even orders equal fixed costs divided by mean contribution before fixed costs, rounded up.

The randomized comparison includes every assignment. The difference is free minus control. For each arm the sample variance of the mean is (second moment minus squared mean) / (assigned minus 1). Add the two variances and take the square root for the standard error. Use 1.96 standard errors on either side. The experiment measures the waiver during launch. Persistence and the effect of opening at night remain unknown.
