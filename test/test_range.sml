(* test_range.sml -- node-semver range / constraint matching. *)

structure RangeTests =
struct
  open Support

  fun sat (vstr, rstr) = S.satisfies (parseExn vstr, rangeExn rstr)

  (* As above, but an exception fails the one check instead of the whole run. *)
  fun outcome (v, r) = Bool.toString (sat (v, r)) handle e => "raised " ^ exnName e
  fun yes (v, r) = Harness.checkString (v ^ " satisfies " ^ r) ("true", outcome (v, r))
  fun no (v, r) = Harness.checkString (v ^ " !satisfies " ^ r) ("false", outcome (v, r))
  fun rejected r =
    Harness.checkBool ("reject \"" ^ r ^ "\"")
      (true, not (Option.isSome (S.parseRange r)) handle _ => false)

  fun run () =
    ( Harness.section "range: caret / tilde / x-range / hyphen / union truth tables"
    ; List.app
        (fn (rstr, yes, no) =>
           ( List.app
               (fn v =>
                  Harness.checkBool (v ^ " satisfies " ^ rstr) (true, sat (v, rstr)))
               yes
           ; List.app
               (fn v =>
                  Harness.checkBool (v ^ " !satisfies " ^ rstr) (false, sat (v, rstr)))
               no ))
        rangeTruth

    ; Harness.section "range: explicit caret boundaries"
    ; Harness.checkBool "^1.2.3 := >=1.2.3 <2.0.0 (1.2.3)" (true, sat ("1.2.3", "^1.2.3"))
    ; Harness.checkBool "^1.2.3 excludes 2.0.0"            (false, sat ("2.0.0", "^1.2.3"))
    ; Harness.checkBool "^0.0.3 excludes 0.0.4"            (false, sat ("0.0.4", "^0.0.3"))

    ; Harness.section "range: comparators"
    ; Harness.checkBool ">=1.0.0 (1.0.0)" (true,  sat ("1.0.0", ">=1.0.0"))
    ; Harness.checkBool ">1.0.0 (1.0.0)"  (false, sat ("1.0.0", ">1.0.0"))
    ; Harness.checkBool "<2.0.0 (1.9.9)"  (true,  sat ("1.9.9", "<2.0.0"))
    ; Harness.checkBool "<=1.2.3 (1.2.3)" (true,  sat ("1.2.3", "<=1.2.3"))
    ; Harness.checkBool "=1.2.3 (1.2.3)"  (true,  sat ("1.2.3", "=1.2.3"))
    ; Harness.checkBool "=1.2.3 (1.2.4)"  (false, sat ("1.2.4", "=1.2.3"))

    ; Harness.section "range: intersection requires all comparators"
    ; Harness.checkBool ">=1.0.0 <2.0.0 (1.5.0)" (true,  sat ("1.5.0", ">=1.0.0 <2.0.0"))
    ; Harness.checkBool ">=1.0.0 <2.0.0 (2.0.0)" (false, sat ("2.0.0", ">=1.0.0 <2.0.0"))

    ; Harness.section "range: prerelease only matches a pinned-prerelease set"
    ; Harness.checkBool "1.2.3-beta.1 !satisfies >=1.0.0" (false, sat ("1.2.3-beta.1", ">=1.0.0"))
    ; Harness.checkBool "1.2.3-beta.2 satisfies >=1.2.3-beta.1 <2.0.0"
        (true, sat ("1.2.3-beta.2", ">=1.2.3-beta.1 <2.0.0"))
    ; Harness.checkBool "1.2.4-beta.1 !satisfies >=1.2.3-beta.1 <2.0.0 (diff tuple)"
        (false, sat ("1.2.4-beta.1", ">=1.2.3-beta.1 <2.0.0"))
    ; Harness.checkBool "release 1.2.3 satisfies >=1.0.0" (true, sat ("1.2.3", ">=1.0.0"))

    ; Harness.section "range: caret with prerelease lower bound"
    ; Harness.checkBool "1.2.3-beta.3 satisfies ^1.2.3-beta.2" (true, sat ("1.2.3-beta.3", "^1.2.3-beta.2"))
    ; Harness.checkBool "1.2.3-beta.1 !satisfies ^1.2.3-beta.2" (false, sat ("1.2.3-beta.1", "^1.2.3-beta.2"))

    ; Harness.section "range: invalid range -> NONE"
    ; Harness.checkBool "reject \">=foo\"" (true, not (Option.isSome (S.parseRange ">=foo")))
    ; Harness.checkBool "reject \"1.2.3 -\"" (true, not (Option.isSome (S.parseRange "1.2.3 -")))

    ; Harness.section "range: bounds at the 2^31 - 1 field cap"
    ; List.app yes
        [ ("2147483647.0.0", "^2147483647.0.0"), ("2147483647.9.9", "^2147483647.0.0")
        , ("2147483647.5.0", "2147483647"), ("2147483647.5.0", "~2147483647")
        , ("2147483647.5.0", "1.0.0 - 2147483647"), ("1.0.0", "<=2147483647")
        , ("1.2147483647.3", "1.2147483647"), ("1.2147483647.3", "~1.2147483647.0")
        , ("0.0.2147483647", "^0.0.2147483647"), ("2.0.0", ">1.2147483647")
        , ("2147483646.5.0", "^2147483646.0.0"), ("2147483647.0.0", ">2147483646") ]
    ; List.app no
        [ ("2147483646.9.9", "^2147483647.0.0"), ("2.0.0", "1.2147483647")
        , ("2.0.0", "~1.2147483647.0"), ("0.1.0", "^0.0.2147483647")
        , ("1.0.0", "^0.2147483647.1"), ("2147483647.0.0", ">2147483647")
        , ("1.2147483647.9", ">1.2147483647"), ("2147483647.0.0", "^2147483646.0.0") ]

    ; Harness.section "range: whitespace after an operator"
    ; List.app yes
        [ ("1.2.3", ">= 1.2.3"), ("1.3.0", "^ 1.2"), ("1.2.9", "~ 1.2.3")
        , ("1.2.9", "~> 1.2.3"), ("2.0.0", "> 1"), ("1.2.3", "= 1.2.3")
        , ("1.2.3", "<=  1.2.3"), ("1.5.0", ">= 1.2 < 2") ]
    ; List.app no
        [ ("1.2.2", ">= 1.2.3"), ("2.0.0", "^ 1.2"), ("1.3.0", "~ 1.2.3")
        , ("1.9.0", "> 1"), ("2.0.0", ">= 1.2 < 2") ]
    ; List.app rejected [">", ">= || 1", "1.2.3 >=", "> > 1", ">= 1 - 2"]

    ; Harness.section "range: descriptors follow the rules of parse"
    ; List.app rejected
        [ "-1.2.3", "+", ".", "1.2.3 -2.3.4", "1..3", "1.", ".1"
        , "01.2.3", "1.02.3", "^00", "1.2.3-a..b", "1.2.3-!!", "1.2.3-"
        , "1.2.3+", "1.2.3+a+b", "1.2.3-01", "1.2-beta", "1-beta", "1.2+", ">=1.2+a..b" ]
    ; List.app yes
        [ ("0.0.0", "0.0.0"), ("1.2.3", "1.2.3+001"), ("1.2.3-0", "1.2.3-0")
        , ("1.2.3-a-b.0a", "1.2.3-a-b.0a"), ("1.0.0", "^1.x.3"), ("1.0.0", "1.x.3") ]
      (* build metadata on a partial version is ignored too, as in node-semver
         7.7.3 (which, unlike this library, rejects it in a hyphen range) *)
    ; List.app yes
        [ ("1.2.9", "1.2+b"), ("1.3.0", ">=1.2+b"), ("1.9.0", "^1+b"), ("1.2.9", "~1.2+b.001")
        , ("1.5.0", "1.x+b"), ("5.0.0", "*+b"), ("2.9.0", "1+a - 2+b") ]
    ; List.app no [("1.3.0", "1.2+b"), ("2.0.0", "^1+b"), ("3.0.0", "1+a - 2+b")]
    ; List.app no [("2.0.0", "^1.x.3"), ("1.2.0-beta", "^1.2.x-alpha")]

    ; Harness.section "range: comparators on a wildcard"
    ; List.app no [("1.0.0", ">*"), ("1.0.0", "<*"), ("0.0.0", ">x"), ("0.0.0", "<X")]
    ; List.app yes [("1.0.0", ">=*"), ("1.0.0", "<=*"), ("1.0.0", "=*")]
    ; yes ("2000000000.0.0", "1.0.0 - *")
    ; no ("0.9.9", "1.0.0 - *")

    ; Harness.section "range: computed upper bounds exclude their prereleases"
    ; List.app no
        [ ("2.0.0-alpha", ">=2.0.0-alpha ^1.0.0"), ("2.0.0-alpha", ">=2.0.0-alpha <2")
        , ("2.0.0-alpha", ">=2.0.0-alpha <=1"), ("2.0.0-0", ">=2.0.0-0 1.x")
        , ("1.3.0-a", ">=1.3.0-a ~1.2.3"), ("2.0.0-a", "2.0.0-a - 1") ]
    ; yes ("2.0.0-alpha", ">=2.0.0-alpha <2.0.0")

    ; Harness.section "maxSatisfying"
    ; let val vs = List.map parseExn ["1.2.0", "1.2.3", "1.9.9", "2.0.0", "0.9.0"]
      in Harness.checkString "max of ^1.2.3"
           ("1.9.9",
            case S.maxSatisfying (vs, rangeExn "^1.2.3") of
               SOME v => S.toString v | NONE => "NONE")
       ; Harness.checkString "max of >=3.0.0 (none)"
           ("NONE",
            case S.maxSatisfying (vs, rangeExn ">=3.0.0") of
               SOME v => S.toString v | NONE => "NONE")
      end )
end
