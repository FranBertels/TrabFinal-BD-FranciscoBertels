# TrabFinal-BD-FranciscoBertels

**Trabalho final da disciplina de Banco de Dados**

## Sobre o projeto

Este projeto consiste em um banco de dados desenvolvido em PostgreSQL para o gerenciamento e a análise de torneios profissionais de *League of Legends*.

Para sua elaboração, foi utilizado como referência o **Worlds 2026**, campeonato mundial oficial de League of Legends, organizado pela Riot Games.

As informações sobre o campeonato, equipes, jogadores e resultados foram obtidas principalmente na [Leaguepedia — Worlds 2026](https://lol.fandom.com/wiki/2026_Season_World_Championship).

Vale ressaltar que algumas informações, como estatísticas individuais, custos e visualizações, foram simuladas para fins acadêmicos.

Embora tenha sido desenvolvido com base no Worlds 2026, o banco de dados também pode ser utilizado para outros torneios, mediante pequenas adaptações.

## Funcionalidades

O banco armazena informações sobre equipes, jogadores, regiões, partidas, estatísticas individuais e coletivas, transmissões e premiações.

As partidas representam séries completas, sejam elas MD1, MD3 ou MD5.

Além das consultas SQL, o projeto utiliza **Views, Functions, Stored Procedures e Triggers** para facilitar o acesso às informações, realizar operações e garantir a integridade dos dados.

O sistema foi pensado principalmente para três grupos de usuários:

### Torcedores

Podem acompanhar as estatísticas de suas equipes e jogadores favoritos, consultar resultados e históricos de partidas, visualizar elencos e identificar jogadores que entraram ou saíram de determinada equipe.

### Jogadores e organizações

Podem consultar o desempenho de jogadores e equipes, comparar estatísticas, verificar taxas de vitória e identificar jogadores disponíveis para contratação.

As organizações também podem realizar operações como contratação, transferência e dispensa de jogadores, mantendo o histórico dos vínculos anteriores.

### Organizadores do evento

Podem registrar e acompanhar partidas, consultar resultados, administrar premiações e analisar a audiência das equipes nas plataformas digitais.

Essas informações permitem identificar quais equipes atraem mais visualizações e acompanhar o desempenho geral do campeonato.

## Tecnologias utilizadas

O projeto foi desenvolvido utilizando as seguintes ferramentas:

- **PostgreSQL 18:** sistema gerenciador de banco de dados relacional.
  - [Download do PostgreSQL](https://www.postgresql.org/download/)
- **Visual Studio Code + ERD Editor (opcional):** utilizados para visualizar o modelo entidade-relacionamento e os relacionamentos entre as tabelas.
  - [Download do VS Code](https://code.visualstudio.com/)
  - [Extensão ERD Editor](https://marketplace.visualstudio.com/items?itemName=dineug.vuerd-vscode)

O PostgreSQL é necessário para executar o banco. O VS Code e o ERD Editor são ferramentas auxiliares.

## Estrutura do banco de dados

O banco é composto por 11 tabelas:

- `evento`
- `fase`
- `regiao`
- `equipe`
- `jogador`
- `jogador_equipe`
- `partida`
- `partida_equipe`
- `estatistica_jogador`
- `transmissao`
- `premiacao`

O projeto também contém Views, Functions, Stored Procedures e Triggers para consultas, cálculos, operações e validações automáticas.

## Ordem de execução

Após instalar e configurar o PostgreSQL, crie um banco de dados vazio e execute os scripts SQL na seguinte ordem:

1. **TrabFinal Tabelas** — Criação das tabelas e seus relacionamentos.
2. **TrabFinal Inserts** — Inserção dos dados do Worlds 2026.
3. **TrabFinal Views** — Criação das consultas armazenadas.
4. **TrabFinal Functions** — Criação das funções de consulta e cálculo.
5. **TrabFinal Procedures** — Criação dos procedimentos de gerenciamento.
6. **TrabFinal Triggers** — Criação dos gatilhos de validação e integridade.

**Importante:** os scripts de inserção foram preparados para tabelas vazias, com os IDs iniciando em 1. A execução dos arquivos deve respeitar a ordem apresentada.

## Observações

Este projeto foi desenvolvido para fins acadêmicos, como parte da avaliação final da disciplina de Banco de Dados.

Os dados do Worlds 2026 foram utilizados como referência para demonstrar o funcionamento do sistema. Algumas informações foram simuladas para permitir consultas e operações que não dependeriam exclusivamente de dados oficiais.

O projeto não possui vínculo oficial com a Riot Games ou com as organizações profissionais citadas.