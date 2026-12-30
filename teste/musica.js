// Tocador de música do Fenda Kart no navegador. Cada música é um mp3 separado (pasta musica/), baixado só
// quando vai tocar: o jogo abre rápido e o celular guarda na memória só a que está tocando.
// A repetição é feita pelo próprio áudio do navegador (loopStart/loopEnd), sem emenda.
(function () {
	var AC = window.AudioContext || window.webkitAudioContext;
	var versao = (document.currentScript && document.currentScript.src.split('?')[1]) || '';
	var ctx = null, geral = null, atual = null, quer = '', pedido = 0, volume = 0, escondida = false, guardadas = {}, ritmo = 1;

	function abre() {
		if (ctx || !AC) return;
		ctx = new AC();
		geral = ctx.createGain();
		geral.gain.value = volume;
		geral.connect(ctx.destination);
	}
	function acorda() { // o navegador só libera som depois de um toque ou tecla
		if (ctx && !escondida && ctx.state !== 'running') ctx.resume().catch(function () {});
	}
	['pointerdown', 'pointerup', 'touchend', 'click', 'keydown'].forEach(function (e) { window.addEventListener(e, acorda, true); });
	document.addEventListener('visibilitychange', function () {
		escondida = document.hidden;
		if (!ctx) return;
		if (escondida) ctx.suspend().catch(function () {}); else acorda();
	});

	function baixa(nome) {
		if (!guardadas[nome]) {
			guardadas[nome] = fetch('musica/' + nome + '.mp3?' + versao).then(function (r) {
				if (!r.ok) throw new Error('musica ' + nome + ' ' + r.status);
				return r.arrayBuffer();
			});
			guardadas[nome].catch(function () { delete guardadas[nome]; });
		}
		return guardadas[nome];
	}
	function decodifica(c, bytes) {
		return new Promise(function (ok, erro) { c.decodeAudioData(bytes.slice(0), ok, erro); });
	}
	function abreMusica(bytes) { // a 32 kHz gasta um terço a menos de memória; se o navegador não aceitar, vai na taxa normal
		try {
			var O = window.OfflineAudioContext || window.webkitOfflineAudioContext;
			return decodifica(new O(2, 1, 32000), bytes).catch(function () { return decodifica(ctx, bytes); });
		} catch (e) { return decodifica(ctx, bytes); }
	}
	function some(m, seg) {
		var t = ctx.currentTime;
		m.g.gain.cancelScheduledValues(t);
		m.g.gain.setValueAtTime(m.g.gain.value, t);
		m.g.gain.linearRampToValueAtTime(0, t + seg);
		m.s.onended = function () { m.s.disconnect(); m.g.disconnect(); m.s = null; };
		m.s.stop(t + seg + 0.05);
	}

	function tenta(nome, ini, fim, meu, vezes) {
		baixa(nome).then(function (b) { return meu === pedido ? abreMusica(b) : null; }).then(function (buf) {
			if (!buf || meu !== pedido) return;
			if (atual) some(atual, 0.35);
			var m = { s: ctx.createBufferSource(), g: ctx.createGain() }, t = ctx.currentTime;
			m.s.buffer = buf;
			m.s.loop = true;
			m.s.loopStart = ini;
			m.s.loopEnd = Math.min(fim, buf.duration);
			m.s.playbackRate.value = ritmo;
			m.g.gain.setValueAtTime(0, t);
			m.g.gain.linearRampToValueAtTime(1, t + 0.08);
			m.s.connect(m.g);
			m.g.connect(geral);
			m.s.start(0, 0.05);
			atual = m;
			console.log('MUSICA ' + nome + ' ' + buf.duration.toFixed(1) + ' s');
		}).catch(function (e) {
			console.log('MUSICA falhou: ' + e.message);
			if (vezes <= 0) { if (meu === pedido) quer = ''; }
			else setTimeout(function () { if (meu === pedido) tenta(nome, ini, fim, meu, vezes - 1); }, 3000);
		});
	}

	window.FendaMusica = {
		// A anterior continua até a nova ficar pronta. Se já for a que está tocando, só segue.
		tocar: function (nome, ini, fim) {
			abre();
			if (!ctx) return;
			acorda();
			this.ritmo(1);
			if (quer === nome) return;
			quer = nome;
			tenta(nome, ini, fim, ++pedido, 3);
		},
		calar: function (seg) {
			quer = '';
			pedido++;
			if (atual) some(atual, seg);
			atual = null;
		},
		preparar: function (nome) { baixa(nome).catch(function () {}); },
		ritmo: function (r) {
			ritmo = r;
			if (atual) atual.s.playbackRate.value = r;
		},
		volume: function (v) {
			volume = v;
			if (geral) geral.gain.setTargetAtTime(v, ctx.currentTime, 0.03);
		}
	};
})();
