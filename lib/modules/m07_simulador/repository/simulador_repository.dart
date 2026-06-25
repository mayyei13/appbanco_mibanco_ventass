/// Resultado de una simulación de crédito (amortización francesa).
class CronogramaCuota {
  const CronogramaCuota({
    required this.numero,
    required this.cuota,
    required this.capital,
    required this.interes,
    required this.saldo,
  });

  final int numero;
  final double cuota;
  final double capital;
  final double interes;
  final double saldo;
}

abstract class SimuladorRepository {
  List<CronogramaCuota> calcularCronograma({
    required double monto,
    required int plazoMeses,
    required double tea,
  });
}

class SimuladorRepositoryImpl implements SimuladorRepository {
  @override
  List<CronogramaCuota> calcularCronograma({
    required double monto,
    required int plazoMeses,
    required double tea,
  }) {
    if (monto <= 0 || plazoMeses <= 0) return [];

    final tasaMensual = tea / 12 / 100;
    final cuota = tasaMensual == 0
        ? monto / plazoMeses
        : monto *
            (tasaMensual * _pow(1 + tasaMensual, plazoMeses)) /
            (_pow(1 + tasaMensual, plazoMeses) - 1);

    var saldo = monto;
    final cronograma = <CronogramaCuota>[];

    for (var i = 1; i <= plazoMeses; i++) {
      final interes = saldo * tasaMensual;
      final capital = cuota - interes;
      saldo = (saldo - capital).clamp(0, double.infinity);

      cronograma.add(CronogramaCuota(
        numero: i,
        cuota: cuota,
        capital: capital,
        interes: interes,
        saldo: saldo,
      ));
    }

    return cronograma;
  }

  double _pow(double base, int exp) {
    var result = 1.0;
    for (var i = 0; i < exp; i++) {
      result *= base;
    }
    return result;
  }
}
