import sqlite3,csv,json,sys
from pathlib import Path
root=Path(__file__).resolve().parent
src=Path(sys.argv[1])
db=sqlite3.connect(':memory:')
for name in ['orders','stores','experiment_assignment','cost_rider_by_hour']:
 with open(src/(name+'.csv'),newline='') as f:
  rows=csv.reader(f)
  cols=next(rows)
  db.execute(f"create table {name}("+','.join(c+' numeric' for c in cols)+')')
  db.executemany(f"insert into {name} values ("+','.join('?'*len(cols))+')',rows)
cost=json.loads((src/'cost_sheet.json').read_text())
db.execute('create table costs(margin,pack,night_cost)')
db.execute('insert into costs values(?,?,?)',[cost[k] for k in ['gross_margin_on_goods','packaging_cost_per_order','night_store_cost_per_store_per_night_inr']])
base,*queries=(root/'analysis.sql').read_text().split('-- Q')
db.executescript(base)
def run(q):
 cur=db.execute(q)
 return [dict(zip([c[0] for c in cur.description],r)) for r in cur]
with open(root/'answers.csv','w',newline='') as f:
 w=csv.writer(f)
 w.writerow(['Question','Result','SQL after shared setup in analysis.sql'])
 for part in queries:
  label,q=part.strip().split('\n',1)
  result=' | '.join(', '.join(f'{k}={v}' for k,v in row.items()) for row in run(q))
  print(label,result)
  w.writerow([label,result,q])
data=[run(q) for q in ['select * from economics','select city,count(*) slots,sum(n=0) empty,sum(n) volume from schedule group by city','select experiment_group,count(*) assigned,sum(orders_night) volume,avg(orders_night) rate,avg(orders_night*orders_night) m2,avg(contribution) cm,avg(contribution*contribution) c2,sum(orders_night>=2) repeats from users group by 1','select min(dt),max(dt),count(*),sum(refund>0) from launch']]
print(data)
(root/'results.json').write_text(json.dumps(data,indent=2))
(root/'dashboard.html').write_text((root/'template.txt').read_text(encoding='utf8').replace('DATASET',json.dumps(data)),encoding='utf8')
assert sum(r['volume'] for r in data[1])==sum(r['volume'] for r in data[2])==29343
assert sum(r['slots'] for r in data[1])==896
assert db.execute("select count(*) from clean where dt>='2026-09-28'").fetchone()[0]==173726
