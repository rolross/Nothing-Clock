import urllib.request
print(urllib.request.urlopen("https://raw.githubusercontent.com/nextcloud/Android-SingleSignOn/master/README.md").read().decode('utf-8'))
