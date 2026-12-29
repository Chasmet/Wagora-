#!/usr/bin/env python3
"""Generate a candidate update manifest only after verifying a signed Android APK."""
import argparse, hashlib, json, pathlib, re, subprocess, urllib.parse
EXPECTED_PACKAGE = "com.sync30.wagora"
EXPECTED_CERT = "0b861b4f30c6ef92b9a4da7c8dc245ec9cc05152f6a481377a3ad0e8b96c4a67"
def run(*cmd):
    return subprocess.check_output(cmd,text=True,stderr=subprocess.STDOUT)
def main():
    p=argparse.ArgumentParser()
    p.add_argument("apk",type=pathlib.Path)
    p.add_argument("url")
    p.add_argument("previous",type=pathlib.Path)
    p.add_argument("--output",type=pathlib.Path,required=True)
    p.add_argument("--apksigner",default="apksigner")
    p.add_argument("--aapt",default="aapt")
    a=p.parse_args()
    u=urllib.parse.urlparse(a.url)
    if u.scheme!="https" or u.netloc!="github.com" or not u.path.startswith("/Chasmet/-WAGORA-/releases/download/") or u.params or u.query or u.fragment:
        p.error("URL HTTPS de release WAGORA attendue")
    before=json.loads(a.previous.read_text())
    if before.get("package_name")!=EXPECTED_PACKAGE or before.get("signer_sha256")!=EXPECTED_CERT:
        p.error("Identité du manifeste précédent invalide")
    cert=run(a.apksigner,"verify","--print-certs",str(a.apk))
    digests=re.findall(r"Signer #\d+ certificate SHA-256 digest:\s*([0-9a-fA-F:]+)",cert)
    if [x.replace(":","").lower() for x in digests]!=[EXPECTED_CERT]:
        p.error("Certificat APK inadéquat")
    bad=run(a.aapt,"dump","badging",str(a.apk))
    m=re.search(r"^package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'",bad,re.M)
    if not m or m[1]!=EXPECTED_PACKAGE or int(m[2])<=int(before["version_code"]):
        p.error("Package ou versionCode non conforme")
    if a.output.resolve()==a.previous.resolve():
        p.error("Écrire un manifeste candidat séparé, puis valider la publication")
    h=hashlib.sha256()
    with a.apk.open("rb") as f:
        for chunk in iter(lambda:f.read(1024*1024),b""):h.update(chunk)
    data={"schema":1,"package_name":EXPECTED_PACKAGE,"channel":"direct-test","available":True,
          "version_code":int(m[2]),"version_name":m[3],"apk_url":a.url,"apk_sha256":h.hexdigest(),
          "apk_size_bytes":a.apk.stat().st_size,"signer_sha256":EXPECTED_CERT,"status":"candidate_verified_local_apk"}
    a.output.write_text(json.dumps(data,indent=2)+"\n")
    print("Candidat validé localement; vérifier le téléchargement réel avant publication.")
if __name__=="__main__":main()
