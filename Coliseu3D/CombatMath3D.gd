extends RefCounted
# CombatMath3D — matematica de combate do Coliseu 3D.
#
# Porta fiel das formulas medidas na base 2.5D (Characters/Character.gd,
# docs/mecanicas-fisica.md e docs/auditoria-jogabilidade.md):
# - Knockback do genero: KB = ((((p/2 + p*d/4) * 200/(w*100/2+100) * 1.4)
#   + 18) * KBG) + BKB, com p = % da vitima DEPOIS do dano.
# - Hitstun: clamp(round(0.4*KB) - 1 + bonus, 5, 240) frames.
# - Angulo Sakurai (361): elevacao 0 -> 45 graus conforme KB 0 -> 300.
# - Shieldstun: floor(dano*0.8 + 2); pushback escala com o dano;
#   shield break: min(180 + %*1.5, 420) frames.
# - Essencia: +1.0 por dano causado, +0.45 por dano sofrido; cheia ->
#   proximo especial Despertado (dano x1.5).
# - DI maximo 9.74 graus; tumble a partir de 80 unidades de KB.
#
# Unidades: o combate e calculado em "unidades do genero" (as mesmas da
# base 2.5D, onde velocidade_px = unidades * 5). A conversao para o
# mundo 3D usa UNIT_TO_M metros por unidade. Na base 2.5D, 1 unidade
# valia ~27,8 px de palco; aqui o palco (plataforma r=14m) e maior em
# relacao aos lancamentos, entao o decaimento horizontal do lancamento
# foi reduzido de 102 u/s^2 (510 px/s^2 medidos) para 62 u/s^2 para
# manter a faixa de KO do pesado (fsmash mata o leve ~85-90% do centro),
# verificado no SmokeColiseu.

const UNIT_TO_M := 0.055
const FPS := 60.0

const TUMBLE_THRESHOLD_UNITS := 80.0
const DI_MAX_RAD := 0.1700 # 9.74 graus
const ESSENCE_GAIN_DEALT := 1.0
const ESSENCE_GAIN_TAKEN := 0.45
const EMPOWERED_MULT := 1.5

# Decaimento horizontal da velocidade de lancamento durante o hitstun
# (unidades/s^2). Base 2.5D: 102 (510 px/s^2). Ajustado p/ a escala 3D.
const LAUNCH_DECAY_UNITS := 62.0


static func knockback_units(percent_after: float, damage: float, weight: float, bkb: float, kbg_factor: float) -> float:
	var p := percent_after
	var kb := ((((p / 2.0 + (p * damage) / 4.0) * 200.0 / (weight * 100.0 / 2.0 + 100.0) * 1.4) + 18.0) * kbg_factor) + bkb
	return kb


static func launch_speed_ms(kb_units: float) -> float:
	return kb_units * UNIT_TO_M


# Angulo Sakurai (361): elevacao em radianos, 0 (rasante) a 45 graus.
static func sakurai_elevation_rad(kb_units: float) -> float:
	return 0.25 * PI * clampf(kb_units / 300.0, 0.0, 1.0)


static func hitstun_frames(kb_units: float, bonus: int) -> int:
	return clampi(int(round(0.4 * kb_units)) - 1 + bonus, 5, 240)


static func shieldstun_frames(damage: float) -> int:
	return int(floor(damage * 0.8 + 2.0))


static func shield_pushback_units(damage: float) -> float:
	# Base 2.5D: clamp(150 + dano*25, 150, 700) px/s -> /5 = unidades.
	return clampf(30.0 + damage * 5.0, 30.0, 140.0)


static func attacker_pushback_units(damage: float) -> float:
	return clampf(16.0 + damage * 1.6, 16.0, 48.0)


static func shield_break_frames(percent: float) -> int:
	return int(minf(180.0 + percent * 1.5, 420.0))


static func frames_to_seconds(frames: float) -> float:
	return frames / FPS
