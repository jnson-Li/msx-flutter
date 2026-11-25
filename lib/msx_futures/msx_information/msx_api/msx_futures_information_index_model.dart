/* 
// Example Usage
Map<String, dynamic> map = jsonDecode(<myJSONString>);
var myRootNode = Root.fromJson(map);
*/ 
class MSXIndexRoot {
    String? s;
    String? p;
    int? t;
    String? o;
    String? c;
    String? h;
    String? l;
    String? a;
    String? v;

    MSXIndexRoot({this.s, this.p, this.t, this.o, this.c, this.h, this.l, this.a, this.v}); 

    MSXIndexRoot.fromJson(Map<String, dynamic> json) {
        s = json['s'];
        p = json['p'];
        t = json['t'];
        o = json['o'];
        c = json['c'];
        h = json['h'];
        l = json['l'];
        a = json['a'];
        v = json['v'];
    }

    Map<String, dynamic> toJson() => {
          's': s,
          'p': p,
          't': t,
          'o': o,
          'c': c,
          'h': h,
          'l': l,
          'a': a,
          'v': v,
        };
}