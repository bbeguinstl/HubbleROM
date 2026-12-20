# HubbleROM

![HubbleROM](docs/assets/banner.jpg)

ROM custom baseada em One UI para a linha **Galaxy S20 (Exynos 990)**, trazendo a
**One UI 9.5 beta (Galaxy S26 Ultra)**. Primeiro alvo: **Galaxy S20+ 4G — y2slte (SM-G985F)**.

> **Status: em desenvolvimento, nunca foi instalada num aparelho.** O build system está
> pronto e testado em partes; o primeiro build real e o primeiro boot ainda não aconteceram.
> Não instale em um aparelho que você não pode deixar em bootloop.

## Como a HubbleROM é montada

A HubbleROM é uma camada (overlay) sobre um build system UN1CA que já roda Android 17 no
Exynos 990:

```
base/      submódulo: bbeguinstl/HubbleROM-Base (fork de At30c/ShitStockModOrSomething, branch seventeen)
           UN1CA + One UI 9 (Android 17) no S20/S20+/S20 Ultra/Note20, kernel com backports
overlay/   arquivos da HubbleROM com o mesmo layout da base (substituem/adicionam)
hubble/    perfis de firmware, kernel, debloat, instalador (copiado para work/hubble)
patches/base/  patches pequenos em scripts da base que não dá para sobrepor
hubble.sh  ponto de entrada
work/      árvore montada (base + overlay + hubble) — gerada, não vai pro git
out/       firmwares, ferramentas, caches e o zip final — gerado, não vai pro git
```

Por que overlay e não um fork copiado: a base tem ~8 GB de prebuilts. Com o submódulo, o
repositório da HubbleROM continua pequeno, os créditos ficam claros e atualizar a base é só
mudar o commit do submódulo ([docs/UPDATING_BASE.md](docs/UPDATING_BASE.md)).

## O desafio técnico principal

O S26 Ultra é **Snapdragon** (system "QSSI"); o S20 é **Exynos** (system "ESSI"). Não existe
One UI 9.5 de um aparelho Exynos (o S26+ beta não foi encontrado). Então:

1. A **fonte** é o S26 Ultra One UI 9.5 beta (SM-S948B).
2. O firmware do **S26+ Exynos One UI 9 (SM-S947B)**, que a base já usa, vira **doador**
   das partes exclusivas do Exynos (libs, HALs, VINTF) — módulo `000_hubble_qssi_to_essi`.
3. O kernel e o vendor continuam os da base (já adaptados ao Android 17).

Isso é inédito e pode não bootar de primeira. O perfil `HUBBLE_SOURCE=base` gera a ROM com a
One UI 9 da base (que já boota) para separar bug da HubbleROM de bug do port da 9.5.
Detalhes: [docs/PORTING_NOTES.md](docs/PORTING_NOTES.md).

## Build rápido (Linux ou WSL2)

```bash
git clone https://github.com/bbeguinstl/HubbleROM ~/HubbleROM
```

```bash
cd ~/HubbleROM && ./hubble.sh setup
```

```bash
./hubble.sh import-fw ~/Downloads/beta3ZZLCs948b.zip SM-S948B EUX
```

```bash
./hubble.sh all
```

`all` faz tudo em ordem e para no primeiro problema: `check` (shellcheck e `tests/run.sh`,
incluindo o `welcome.tsv`), `doctor` (ferramentas, RAM, disco, base, firmware) e `build`.
Também aceita o zip do beta (`./hubble.sh all ~/Downloads/beta3ZZLCs948b.zip`) e importa
se ainda não tiver importado.

O zip sai em `out/HubbleROM_*.zip`, instalável no **TWRP** e no **OrangeFox**.
Guia completo (dependências, WSL2, disco, RAM): [docs/BUILDING.md](docs/BUILDING.md).

## Atualizações (OTA)

A ROM se atualiza pelo app **Atualização de software** da Samsung, como na ShitStockMod do
At30c (o sistema vem da base): ele busca as releases da HubbleROM, baixa e instala pelo TWRP.
As atualizações são assinadas com a chave própria da HubbleROM, criada uma vez com
`./hubble.sh ota key` e guardada fora do repositório (faça backup!). Veja
[docs/OTA.md](docs/OTA.md).

## Opções

| Variável | Valores | Padrão |
|---|---|---|
| `HUBBLE_TARGET` | `y2slte`, `z3s` (mantido pelo Pincula); aparelhos e mantenedores em [docs/DEVICES.md](docs/DEVICES.md) | `y2slte` |
| `HUBBLE_SOURCE` | `s26u` (One UI 9.5 beta), `base` (One UI 9 da base) | `s26u` |
| `HUBBLE_KERNEL` | `gmkernel` (Linux 7.2; por enquanto só tela, touch, bateria, suspensão e DVFS funcionam), `base` (kernel da base, tudo funciona), `gmkernel-src` (compila o GMKERNEL com os patches de `hubble/kernel/gmkernel/<aparelho>/`), `prebuilt`, `custom` ([docs/KERNEL.md](docs/KERNEL.md)) | `gmkernel` no y2slte, `base` nos outros |
| `HUBBLE_DEBLOAT` | `light` (lista da base), `full` (+ `hubble/debloat/full.list`) | `light` |
| `HUBBLE_ABOUT_DEVICE` | `source` ("Sobre o telefone" mostra Galaxy S26 Ultra / SM-S948B), `real` (Galaxy S20+ / SM-G985F); ver docs/BRANDING.md | `source` |

Coloque as escolhas em `hubble.local.env` (modelo em `hubble.local.env.example`).

Na instalação, o zip pergunta pelas teclas de volume se deve instalar o kernel da HubbleROM
(Vol+) ou manter o kernel atual (Vol-). Sem resposta em 10 s, instala.

## Ajudar no projeto

Leia [AGENTS.md](AGENTS.md) (regras para pessoas e IAs), [docs/ROADMAP.md](docs/ROADMAP.md)
e [CREDITS.md](CREDITS.md).

## Licença

GPL-3.0-or-later, como a UN1CA e a base. Veja [LICENSE](LICENSE) e [CREDITS.md](CREDITS.md).
