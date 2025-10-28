defmodule Semaphore do
  @moduledoc """
  Implementa un semáforo simple usando procesos y mensajes.
  Controla el acceso concurrente a un número limitado de recursos.
  """

  # Inicia el proceso semáforo con el número de recursos disponibles (máquinas)
  def start(count) do
    spawn(fn -> loop(count, []) end)
  end

  # Bucle principal del semáforo
  defp loop(available, waiting) do
    receive do
      {:wait, from} ->
        if available > 0 do
          # Hay máquinas disponibles → concede acceso
          send(from, :ok)
          loop(available - 1, waiting)
        else
          # No hay máquinas → pone al cliente en espera
          send(from, :waiting)
          loop(available, waiting ++ [from])
        end

      {:signal} ->
        cond do
          waiting != [] ->
            # Despierta al primer cliente esperando
            [next | rest] = waiting
            send(next, :ok)
            loop(available, rest)

          true ->
            # No hay nadie esperando → incrementa recursos disponibles
            loop(available + 1, waiting)
        end
    end
  end
end

defmodule Laundry do
  @moduledoc """
  Simula una lavandería con máquinas de lavado limitadas.
  Cada cliente es un proceso concurrente (Task) que usa el semáforo.
  """

  def start(num_clients, num_machines) do
    semaphore = Semaphore.start(num_machines)

    clients =
      for i <- 1..num_clients do
        Task.async(fn -> client(i, semaphore) end)
      end

    # Esperar que todos los clientes terminen
    Enum.each(clients, &Task.await(&1, :infinity))
  end

  defp client(id, semaphore) do
    IO.puts("Cliente #{id} quiere usar una máquina...")
    send(semaphore, {:wait, self()})

    receive do
      :ok ->
        lavar(id, semaphore)

      :waiting ->
        IO.puts("Cliente #{id} espera porque no hay máquinas disponibles.")
        wait_for_turn(id, semaphore)
    end
  end

  defp wait_for_turn(id, semaphore) do
    receive do
      :ok ->
        IO.puts("Cliente #{id} ahora obtuvo una máquina y comienza a lavar.")
        lavar(id, semaphore)
    end
  end

  defp lavar(id, semaphore) do
    IO.puts("Cliente #{id} está lavando la ropa...")
    :timer.sleep(Enum.random(1000..3000))
    IO.puts("Cliente #{id} terminó de lavar y libera la máquina.")
    send(semaphore, {:signal})
  end
end

defmodule Main do
  @moduledoc """
  Punto de entrada principal del programa.
  """

  def main do
    num_clients = 8   # cantidad de clientes
    num_machines = 3  # cantidad de máquinas d  isponibles

    IO.puts("🧺 Iniciando lavandería con #{num_machines} máquinas y #{num_clients} clientes...\n")
    Laundry.start(num_clients, num_machines)
    IO.puts("\n✅ Todos los clientes terminaron de lavar.")
  end
end

# Ejecutar el main automáticamente
Main.main()
