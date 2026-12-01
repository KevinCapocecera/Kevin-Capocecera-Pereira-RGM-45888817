String somenteDigitos(String texto) => texto.replaceAll(RegExp(r'\D'), '');

/// Mínimo de 8 caracteres, com pelo menos uma letra e um número (RNF01).
bool senhaForte(String senha) =>
    RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,}$').hasMatch(senha);

bool emailValido(String email) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());

const int tamanhoMaximoTexto = 80;
