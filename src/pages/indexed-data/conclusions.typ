#import "../stdlib.typ": info, warning, solution
== Conclusions
<sec:indexed-data:conclusions>


In this chapter we looked at indexed data. The key idea of indexed types is to encode equality constraints that a type parameter equals some type. With indexed data these constraints are encoded in the data and we discover them when we destructure the data. In this way indexed data is a producer of equalities. In @sec:indexed-codata we'll see the dual, indexed codata, which is a consumer of equalities.

Indexed types build on phantom types. The earliest reference I've found to phantom types is #cite(<leijen00:dsec>, form: "prose"). Type equalities were added soon afterwards, creating what we now know as generalized algebraic data types or indexed data @cheney03:first-class @hongwei03:grdc @sheard08:type-equality. Most work on generalized algebraic data types is concerned with type inference algorithms (e.g. @peyton-jones06:gadts), which is not so relevant to the working programmer. #cite(<lin10:pointwise>, form: "prose") is not different in this respect, but it does have a particularly clear breakdown of how GADTs are used in the most common case.
