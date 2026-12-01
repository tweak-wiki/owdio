import 'package:flutter_test/flutter_test.dart';

void   main(  ) {
    test('deliberately unformatted scratch test', () {
  var x=1+2;
      expect(x, equals(3));
    expect(add(1,2), equals(3));
    });
}

int add(int a,int b){return a+b;}
