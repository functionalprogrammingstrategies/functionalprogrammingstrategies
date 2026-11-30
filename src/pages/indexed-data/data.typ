#import "../stdlib.typ": info, warning, solution
== Defining Indexed Data
<sec:indexed-data:definition>


The key idea of indexed data is to encode type equalities in data.
When we come to inspect the data (usually, via structural recursion) we discover these equalities, which in turn limit what values we can produce.
Also, remember that indexed data is often known as generalized algebraic data types.
We are using the simpler term indexed data to emphasise the relationship to indexed codata,
and also because it's much easier to type!

Concretely, indexed data in Scala occurs when:

+ we define a sum type with at least one type parameter; and
+ cases within the sum instantiate that type parameter with a concrete type.

Let's see an example. Imagine we are implementing a programming language. We need some representation of values within the language.
Suppose our language supports strings, integers, and doubles, which we will represent with the corresponding Scala types.
The code below shows how we can implement this as a standard algebraic data type.

```scala mdoc:silent
enum Value {
  case VString(value: String)
  case VInt(value: Int)
  case VDouble(value: Double)
}

```

Using indexed data we can use the alternate implementation below.

```scala mdoc:reset:silent
enum Value[A] {
  case VString(value: String) extends Value[String]
  case VInt(value: Int) extends Value[Int]
  case VDouble(value: Double) extends Value[Double]
}
```

This is indexed data, as it meets the criteria above: we have a type parameter `A` that is instantiated with a concrete type in the cases `VString`, `VInt`, and `VDouble`.
It's quite easy to use indexed data in Scala, and people often do so not knowing that it is anything special.
The natural next question is why is this useful?
It will take a more involved example to show why, so in @sec:indexed-data:path we'll dive into one that makes good use of indexed data: matching HTTP requests.
