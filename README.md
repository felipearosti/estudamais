# EstudaMais

Aplicativo Flutter Web para organizacao de estudos, criado para atender ao Projeto Pratico - Parte 2.

## Tema

O EstudaMais permite que cada usuario organize:

- Disciplinas
- Tarefas
- Provas
- Materiais de estudo

O app tambem possui pesquisa de tarefas e consumo da API publica Open Library.

## Requisitos atendidos

- RF001: login com Firebase Authentication usando e-mail e senha.
- RF001: recuperacao de senha por e-mail.
- RF002: cadastro de usuario com nome, telefone, curso e periodo.
- RF002: dados extras salvos na colecao `usuarios`.
- RF002: validacao de senha com tamanho minimo, maiuscula, minuscula e caractere especial.
- RF003: insercao em quatro colecoes do Firestore: `disciplinas`, `tarefas`, `provas`, `materiais`.
- RF003: cada colecao tem pelo menos cinco campos e todos os documentos recebem `userId`.
- RF004: atualizacao de dados em todas as colecoes.
- RF005: exibicao em tempo real com `StreamBuilder` e `ListView`.
- RF006: tela exclusiva de pesquisa em `tarefas`, com ordenacao e busca sem diferenciar maiusculas.
- RF007: consumo de API publica em "API Livros".
- RNF: preparado para Flutter SDK, Firebase e Firebase Hosting.

## Firebase

Este repositorio ja esta configurado para o projeto Firebase:

```text
estudamais-d15e7
```

Link publicado:

```text
https://estudamais-d15e7.web.app
```

Servicos usados:

- Firebase Authentication com e-mail e senha.
- Cloud Firestore.
- Firebase Hosting.

