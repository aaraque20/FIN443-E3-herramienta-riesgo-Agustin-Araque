# Reimplementacion INDEPENDIENTE (pandas/numpy/scipy; no usa nada de herramienta_E3.R) de las series, de 10 metricas del D4 y
# de 10 del D6. Compara contra el resultados_E3.csv de la herramienta.
# Uso: python independiente.py <carpeta_datos> <RUT> <resultados_E3.csv>        Dependencias: pandas numpy scipy
import sys, numpy as np, pandas as pd
from scipy.stats import norm, chi2
D=sys.argv[1]; RUT=sys.argv[2]
c=pd.read_csv(f"{D}/carteras_E3.csv",dtype=str); c=c[c.rut==RUT]; w=c.set_index("id").peso.astype(float)
m=pd.read_csv(f"{D}/maestro_emisores.csv",dtype=str); m["d"]=pd.to_datetime(m.desde); m["h"]=pd.to_datetime(m.hasta.replace("9999-12-31","2099-12-31"))
s=pd.read_csv(f"{D}/precios_SCL.csv",sep=";",dtype=str); s["f"]=pd.to_datetime(s.fecha,format="%d/%m/%Y"); s["P"]=s.cierre.str.replace(",",".").astype(float); s["v"]=s.version.astype(int)
n=pd.read_csv(f"{D}/precios_NYC.csv",dtype={"date":str,"ticker":str}); n["f"]=pd.to_datetime(n.date); n["P"]=n.close.astype(float); n["v"]=n.version.astype(int)
A=pd.concat([s[["f","ticker","P","v"]],n[["f","ticker","P","v"]]])
dias=np.array(sorted(A.f.unique()))
A=A.sort_values(["ticker","f","v"]).drop_duplicates(["ticker","f"],keep="last")
A=A.merge(m[["id","ticker","d","h","bolsa"]],on="ticker"); A=A[(A.f>=A.d)&(A.f<=A.h)]
q=pd.read_csv(f"{D}/salidas_de_bolsa.csv",sep=";",dtype=str); q["ud"]=pd.to_datetime(q.ultimo_dia); q["rf"]=q.retorno_final.str.replace(",",".").astype(float)
A=A.merge(q[["id","ud"]],on="id",how="left"); A=A[A.ud.isna()|(A.f<=A.ud)]
t=pd.read_csv(f"{D}/tipo_cambio.csv",sep=";",dtype=str); t["f"]=pd.to_datetime(t.fecha,format="%d-%m-%Y"); t["X"]=t.clp_por_usd.str.replace(",",".").astype(float); t=t.sort_values("f")[["f","X"]]
A=A.sort_values("f"); A=pd.merge_asof(A,t,on="f"); A["X"]=np.where(A.bolsa=="NYC",1.0,A.X)
e=pd.read_csv(f"{D}/eventos_corporativos.csv",dtype={"ticker":str,"fecha":str,"tipo":str,"valor":float}); e["f"]=pd.to_datetime(e.fecha)
e=e.merge(m[["id","ticker","d","h"]],on="ticker"); e=e[(e.f>=e.d)&(e.f<=e.h)]
sp=e[e.tipo=="SPLIT"].groupby(["id","f"]).valor.prod().rename("k").reset_index(); dv=e[e.tipo=="DIVIDENDO"].groupby(["id","f"]).valor.sum().rename("D").reset_index()
A=A.merge(sp,on=["id","f"],how="left").merge(dv,on=["id","f"],how="left").fillna({"k":1.0,"D":0.0}).sort_values(["id","f"])
g=A.groupby("id"); A["r"]=((A.P*A.k+A.D)/A.X)/(g.P.shift()/g.X.shift())-1; A["rpx"]=((A.P*A.k)/A.X)/(g.P.shift()/g.X.shift())-1
Aok=A.dropna(subset=["r"])
idx=pd.DatetimeIndex(dias)
S=Aok.groupby("f").r.sum().reindex(idx).fillna(0.0); N=Aok.groupby("f").r.count().reindex(idx).fillna(0.0)
for _,r in q.iterrows():
    if r.id in set(A.id):
        pos=np.searchsorted(dias,np.datetime64(r.ud),side="right")
        if pos<len(dias): S.iloc[pos]+=r.rf; N.iloc[pos]+=1
rm=(S/N.where(N>0,1)).where(N>0,0.0)
W=Aok[Aok.id.isin(w.index)].pivot(index="f",columns="id",values="r").reindex(idx).reindex(columns=w.index).fillna(0.0)
Wp=Aok[Aok.id.isin(w.index)].pivot(index="f",columns="id",values="rpx").reindex(idx).reindex(columns=w.index).fillna(0.0)
for _,r in q[q.id.isin(w.index)].iterrows():
    pos=np.searchsorted(dias,np.datetime64(r.ud),side="right")
    if pos<len(dias): W.iloc[pos,W.columns.get_loc(r.id)]=r.rf; Wp.iloc[pos,Wp.columns.get_loc(r.id)]=r.rf
rp=(W*w).sum(axis=1); rpp=(Wp*w).sum(axis=1)
# --- D4 (10 metricas) con parametros_riesgo
P=pd.read_csv(f"{D}/parametros_riesgo.csv"); al=float(P.alfa[0]); v=int(P.ventana[0]); ini=pd.Timestamp(P.inicio[0])
r=rp[rp.index>=ini].values; rmm=rm[rm.index>=ini].values; L=-r; nn=len(L); z=norm.ppf(al)
VH=np.quantile(L,al); ES=L[L>=VH].mean(); VN=-r.mean()+L.std(ddof=1)*z; ESN=-r.mean()+L.std(ddof=1)*norm.pdf(z)/(1-al)
tt=np.arange(v,nn); vh=np.array([np.quantile(L[t-v:t],al) for t in tt]); I=(L[tt]>vh).astype(int)
def kup(I,al):
    T=len(I);N_=I.sum();p=1-al; ll=lambda a,b: 0 if a==0 else a*np.log(b)
    return -2*(ll(T-N_,1-p)+ll(N_,p)-ll(T-N_,1-N_/T)-ll(N_,N_/T))
def ind(I):
    a=I[:-1];b=I[1:]; n00=((a==0)&(b==0)).sum();n01=((a==0)&(b==1)).sum();n10=((a==1)&(b==0)).sum();n11=((a==1)&(b==1)).sum()
    ll=lambda x,p: 0 if x==0 else x*np.log(p); p01=n01/(n00+n01); p11=n11/(n10+n11) if n10+n11>0 else 0; p1=(n01+n11)/(n00+n01+n10+n11)
    return -2*(ll(n00+n10,1-p1)+ll(n01+n11,p1)-(ll(n00,1-p01)+ll(n01,p01)+ll(n10,1-p11)+ll(n11,p11)))
uc=kup(I,al); cc=uc+ind(I)
d4={"N_DIAS":nn,"RET_ACUM":np.prod(1+r)-1,"VAR_HIST":VH,"ES_HIST":ES,"VAR_NORMAL":VN,"ES_NORMAL":ESN,"BT_INCUMPL_HIST":I.sum(),"KUPIEC_PVALOR":1-chi2.cdf(uc,1),"CHRIST_PVALOR_CC":1-chi2.cdf(cc,2),"BETA_MERCADO":np.cov(r,rmm,ddof=1)[0,1]/np.var(rmm,ddof=1)}
# --- D6
P6=pd.read_csv(f"{D}/parametros_D6.csv"); ini6=pd.Timestamp(P6.inicio[0]); fin6=pd.Timestamp(P6.fin_estimacion[0]); lam=float(P6["lambda"][0]); v6=int(P6.ventana[0]); al6=float(P6.alfa[0])
tb=pd.read_csv(f"{D}/tbill_3m.csv",dtype=str); tb["f"]=pd.to_datetime(tb.DATE,format="%m/%d/%Y"); tb=tb[tb.DTB3!="."].copy(); tb["x"]=tb.DTB3.astype(float); tb=tb.sort_values("f")
fu=rp.index[rp.index>=ini6]; rr=rp[fu].values; rmk=rm[fu].values
rfs=pd.merge_asof(pd.DataFrame({"f":fu}),tb[["f","x"]],on="f")["x"].values/100/252
is_=fu<=fin6; n6=is_.sum(); ex=(rr-rfs)[is_]; exm=(rmk-rfs)[is_]; eb=ex.mean()
Lg=int(np.floor(4*(n6/100)**(2/9)))
def gam(x,j): d=x-x.mean(); return (d[j:]*d[:len(d)-j]).sum()/len(d)
Vn=gam(ex,0)+2*sum((1-j/(Lg+1))*gam(ex,j) for j in range(1,Lg+1))
X=np.column_stack([np.ones(n6),exm]); XtXi=np.linalg.inv(X.T@X); b=XtXi@X.T@ex; u=ex-X@b
Sh=sum(u[t]**2*np.outer(X[t],X[t]) for t in range(n6))
for j in range(1,Lg+1):
    wj=1-j/(Lg+1)
    for t in range(j,n6): Sh+=wj*u[t]*u[t-j]*(np.outer(X[t],X[t-j])+np.outer(X[t-j],X[t]))
sen=np.sqrt(np.diag(XtXi@Sh@XtXi))
rI=rr[is_]; s0=rI.var(ddof=1)
def ll_g(a,bb,rv):
    h=np.empty(len(rv));h[0]=s0;om=(1-a-bb)*s0
    for t in range(1,len(rv)): h[t]=om+a*rv[t-1]**2+bb*h[t-1]
    return -0.5*np.sum(np.log(2*np.pi)+np.log(h)+rv**2/h)
best=(-1e300,None)
for ia in range(1,31):
    for ib in range(50,99):
        if ia+ib>99: continue
        l=ll_g(ia/100,ib/100,rI)
        if l>best[0]: best=(l,(ia/100,ib/100))
ga,gb=best[1]; Nn=len(rr); om=(1-ga-gb)*s0
hg=np.empty(Nn);he=np.empty(Nn);hg[0]=he[0]=s0
for t in range(1,Nn): hg[t]=om+ga*rr[t-1]**2+gb*hg[t-1]; he[t]=lam*he[t-1]+(1-lam)*rr[t-1]**2
oos=np.where(~is_)[0]; hh=np.array([rr[t-v6:t].var(ddof=1) for t in oos])
ql=lambda h: np.mean(np.log(h)+rr[oos]**2/h)
qh,qe,qg=ql(hh),ql(he[oos]),ql(hg[oos])
d6={"T_CLASICO":eb/(ex.std(ddof=1)/np.sqrt(n6)),"T_NW":eb/np.sqrt(Vn/n6),"ALFA_ANUAL":252*b[0],"T_ALFA_NW":b[0]/sen[0],"GARCH_ALFA":ga,"GARCH_BETA":gb,"QLIKE_HIST":qh,"QLIKE_EWMA":qe,"QLIKE_GARCH":qg,"MEJOR_MODELO":int(np.argmin([qh,qe,qg]))+1}
R=pd.read_csv(sys.argv[3]).set_index("metrica").valor
mx=0
for k,vv in {**d4,**d6}.items():
    rel=abs(vv-R[k])/max(abs(R[k]),1e-300); mx=max(mx,rel); print("%-18s python=% .12g  herramienta=% .12g  rel=%.1e"%(k,vv,R[k],rel))
print("MAX REL (20 metricas D4+D6):",mx)
