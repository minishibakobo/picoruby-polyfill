require_relative "check"

check("String#insert in ASCII", "abXcd") { "abcd".insert(2, "X") }
check("String#insert after multibyte characters", "あいXうabc") { "あいうabc".insert(2, "X") }
check("String#insert with a multibyte string", "→あ") { "あ".insert(0, "→") }
check("String#insert at the end", "あx") { "あ".insert(1, "x") }
check("String#insert with a negative index", "あいXう") { "あいう".insert(-2, "X") }
check("String#insert with -1", "あいうX") { "あいう".insert(-1, "X") }
check("String#insert at the character index rindex answers", "あ</p>\nX</body>\n") { s = "あ</p>\n</body>\n"; s.insert(s.rindex("</body>"), "X") }
check("String#insert answers the receiver", true) { s = +"あ"; s.equal?(s.insert(0, "x")) }
check("String#insert past the end", [IndexError, "index 5 out of string"]) { begin; "あ".insert(5, "x"); rescue => e; [e.class, e.message]; end }
check("String#insert before the start", [IndexError, "index -5 out of string"]) { begin; "abc".insert(-6, "x"); rescue => e; [e.class, e.message]; end }
check("String#insert on a frozen string", [FrozenError, "can't modify frozen String: \"abc\""]) { begin; "abc".freeze.insert(1, "x"); rescue => e; [e.class, e.message]; end }
check_finish
