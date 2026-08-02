import requests
import os
import sys

URLS = [
    "https://raw.githubusercontent.com/skywind3000/ECDICT/master/ecdict.csv",
    "https://ghproxy.com/https://raw.githubusercontent.com/skywind3000/ECDICT/master/ecdict.csv",
    "https://raw.gitcode.com/gh_mirrors/ec/ECDICT/raw/master/ecdict.csv",
]

OUTPUT = "temp/ecdict.csv"

def download():
    os.makedirs("temp", exist_ok=True)
    for url in URLS:
        print(f"Trying {url} ...")
        try:
            resp = requests.get(url, stream=True, timeout=30)
            if resp.status_code == 200:
                total = int(resp.headers.get('content-length', 0))
                print(f"  Status: OK, Size: {total / 1024 / 1024:.1f} MB")
                with open(OUTPUT, 'wb') as f:
                    downloaded = 0
                    for chunk in resp.iter_content(chunk_size=8192):
                        if chunk:
                            f.write(chunk)
                            downloaded += len(chunk)
                            if downloaded % (1024 * 1024) == 0:
                                print(f"  Downloaded: {downloaded / 1024 / 1024:.1f} MB")
                print(f"  Saved to {OUTPUT}")
                return True
            else:
                print(f"  Status: {resp.status_code}")
        except Exception as e:
            print(f"  Error: {e}")
    return False

if __name__ == '__main__':
    if download():
        print("Download successful!")
    else:
        print("All download attempts failed.")
        sys.exit(1)
