void main() {
  final u = Uri.parse('http://jwglxt.hzxy.edu.cn/sso/jziotlogin;jsessionid=89EC59C8D002E730CAD9331A03264056');
  print('path=${u.path}');
  print('toString=$u');
  print('data=${u.data}');
  final u2 = Uri(scheme: 'http', host: 'jwglxt.hzxy.edu.cn', path: '/sso/jziotlogin;jsessionid=ABC');
  print('path2=${u2.path}');
}
