/* ============================================================
   CR-RACES - RACING NUI CONTROLLER
   ============================================================ */

(function() {
    'use strict';

    // --------------------------------------------------------
    // ELEMENTS
    // --------------------------------------------------------
    let elements = {};
    let countdownInterval = null;
    let hudUpdateInterval = null;
    let inviteTimeout = null;

    function initElements() {
        elements = {
            hud: document.getElementById('race-hud'),
            hudSpeed: document.getElementById('hud-speed'),
            hudSpeedArc: document.getElementById('speed-arc-fill'),
            hudTimer: document.getElementById('hud-timer'),
            hudLap: document.getElementById('hud-lap'),
            hudCheckpoint: document.getElementById('hud-checkpoint'),
            positionBadge: document.getElementById('race-position-badge'),
            positionNumber: document.getElementById('position-number'),
            positionSuffix: document.getElementById('position-suffix'),
            positionTotal: document.getElementById('position-total'),
            leaderboard: document.getElementById('race-leaderboard'),
            lbEntries: document.getElementById('lb-entries'),
            countdown: document.getElementById('race-countdown'),
            countdownNumber: document.getElementById('countdown-number'),
            lobby: document.getElementById('race-lobby'),
            lobbyTrackName: document.getElementById('lobby-track-name'),
            lobbyFee: document.getElementById('lobby-fee'),
            lobbyLaps: document.getElementById('lobby-laps'),
            lobbyCheckpoints: document.getElementById('lobby-checkpoints'),
            lobbyPlayerList: document.getElementById('lobby-player-list'),
            lobbyPlayerCount: document.getElementById('lobby-player-count'),
            lobbyBtnStart: document.getElementById('lobby-btn-start'),
            lobbyBtnLeave: document.getElementById('lobby-btn-leave'),
            results: document.getElementById('race-results'),
            resultsList: document.getElementById('results-list'),
            resultsTrack: document.getElementById('results-track'),
            resultsClose: document.getElementById('results-close'),
            invite: document.getElementById('race-invite'),
            inviteTrack: document.getElementById('invite-track'),
            inviteDetails: document.getElementById('invite-details'),
            inviteBtnAccept: document.getElementById('invite-btn-accept'),
            inviteBtnDecline: document.getElementById('invite-btn-decline'),
            checkpointFlash: document.getElementById('checkpoint-flash'),
            checkpointText: document.getElementById('checkpoint-text'),
            ghostIndicator: document.getElementById('ghost-indicator'),
            lapBanner: document.getElementById('lap-banner'),
            lapText: document.getElementById('lap-text'),
            lapTime: document.getElementById('lap-time'),
            finishBanner: document.getElementById('finish-banner'),
            finishPosition: document.getElementById('finish-position'),
            finishTime: document.getElementById('finish-time'),
            notifyContainer: document.getElementById('race-notify-container'),
        };
    }

    // --------------------------------------------------------
    // UTILITIES
    // --------------------------------------------------------
    function formatTimer(ms) {
        if (!ms || ms < 0) return '00:00.000';
        var totalSec = Math.floor(ms / 1000);
        var min = Math.floor(totalSec / 60);
        var sec = totalSec % 60;
        var millis = ms % 1000;
        return String(min).padStart(2, '0') + ':' +
               String(sec).padStart(2, '0') + '.' +
               String(millis).padStart(3, '0');
    }

    function getPositionSuffix(pos) {
        return 'o';
    }

    function getPositionClass(pos) {
        if (pos === 1) return 'p1';
        if (pos === 2) return 'p2';
        if (pos === 3) return 'p3';
        return '';
    }

    function showElement(el) {
        if (el) el.classList.add('active');
    }

    function hideElement(el) {
        if (el) el.classList.remove('active');
    }

    function tempShow(el, duration) {
        showElement(el);
        setTimeout(function() { hideElement(el); }, duration || 2000);
    }

    // --------------------------------------------------------
    // SPEED ARC SVG
    // --------------------------------------------------------
    var ARC_TOTAL = 126; // approx stroke-dasharray for the arc path

    function updateSpeedArc(speed) {
        if (!elements.hudSpeedArc) return;
        var maxSpeed = 300;
        var pct = Math.min(speed / maxSpeed, 1);
        var offset = ARC_TOTAL - (ARC_TOTAL * pct);
        elements.hudSpeedArc.style.strokeDashoffset = offset;
    }

    // --------------------------------------------------------
    // ACTION HANDLERS
    // --------------------------------------------------------
    var actions = {
        showLobby: function(data) {
            hideElement(elements.hud);
            hideElement(elements.positionBadge);
            hideElement(elements.leaderboard);
            hideElement(elements.results);
            hideElement(elements.finishBanner);

            if (elements.lobbyTrackName) elements.lobbyTrackName.textContent = data.trackName;
            if (elements.lobbyFee) elements.lobbyFee.textContent = data.entryFee > 0 ? ('$' + data.entryFee.toLocaleString()) : 'GRATIS';
            if (elements.lobbyLaps) elements.lobbyLaps.textContent = data.laps;
            if (elements.lobbyCheckpoints) elements.lobbyCheckpoints.textContent = data.checkpoints;

            showElement(elements.lobby);
        },

        updateLobby: function(data) {
            if (!elements.lobbyPlayerList) return;
            elements.lobbyPlayerList.innerHTML = '';

            if (data.participants) {
                data.participants.forEach(function(p, i) {
                    var div = document.createElement('div');
                    div.className = 'lobby-player' + (i === 0 ? ' host' : '');
                    div.innerHTML =
                        '<span class="lobby-player-pos">#' + (i + 1) + '</span>' +
                        '<span class="lobby-player-name">' + escapeHtml(p.name) + '</span>';
                    elements.lobbyPlayerList.appendChild(div);
                });
            }

            if (elements.lobbyPlayerCount) {
                elements.lobbyPlayerCount.textContent = (data.count || 0) + '/' + (data.maxPlayers || 12);
            }
        },

        countdown: function(data) {
            hideElement(elements.lobby);
            showElement(elements.countdown);

            var remaining = data.seconds;

            if (countdownInterval) clearInterval(countdownInterval);

            function tick() {
                if (!elements.countdownNumber) return;

                if (remaining <= 0) {
                    elements.countdownNumber.textContent = 'GO!';
                    elements.countdownNumber.className = 'countdown-number go';
                    elements.countdownNumber.style.opacity = '1';
                    elements.countdownNumber.style.animation = 'countdownPulse 1s ease-out';

                    setTimeout(function() {
                        hideElement(elements.countdown);
                    }, 1200);

                    if (countdownInterval) clearInterval(countdownInterval);
                    return;
                }

                if (remaining <= 3) {
                    elements.countdownNumber.textContent = remaining;
                    elements.countdownNumber.className = 'countdown-number';
                    elements.countdownNumber.style.opacity = '1';
                    elements.countdownNumber.style.animation = 'none';
                    void elements.countdownNumber.offsetWidth; // reflow
                    elements.countdownNumber.style.animation = 'countdownPulse 1s ease-out';
                } else {
                    elements.countdownNumber.textContent = '';
                    elements.countdownNumber.style.opacity = '0';
                }

                remaining--;
            }

            tick();
            countdownInterval = setInterval(tick, 1000);
        },

        countdownTick: function(data) {
            // handled by countdown interval
        },

        raceStart: function(data) {
            hideElement(elements.countdown);
            hideElement(elements.lobby);
            showElement(elements.hud);
            showElement(elements.positionBadge);
            showElement(elements.leaderboard);
        },

        updateHUD: function(data) {
            if (elements.hudSpeed) {
                elements.hudSpeed.innerHTML = data.speed + '<span class="unit"> KM/H</span>';
            }
            updateSpeedArc(data.speed);

            if (elements.hudTimer) {
                elements.hudTimer.textContent = formatTimer(data.time);
            }
            if (elements.hudLap) {
                elements.hudLap.textContent = data.lap + '/' + data.totalLaps;
            }
            if (elements.hudCheckpoint) {
                elements.hudCheckpoint.textContent = data.checkpoint + '/' + data.totalCheckpoints;
            }
        },

        updatePositions: function(data) {
            // Position badge
            var myPos = data.myPosition || 1;
            if (elements.positionNumber) {
                elements.positionNumber.textContent = myPos;
                elements.positionNumber.className = 'position-number';
            }
            if (elements.positionSuffix) {
                elements.positionSuffix.textContent = getPositionSuffix(myPos);
            }
            if (elements.positionTotal) {
                elements.positionTotal.textContent = 'de ' + (data.totalRacers || 1);
            }

            // Leaderboard
            if (!elements.lbEntries) return;
            elements.lbEntries.innerHTML = '';

            var standings = data.standings || [];
            standings.forEach(function(s, i) {
                var pos = i + 1;
                var isMe = (pos === myPos);
                var classes = 'lb-entry';
                classes += ' ' + getPositionClass(pos);
                if (isMe) classes += ' me';
                if (s.finishTime && s.finishTime > 0) classes += ' finished';
                if (s.dnf) classes += ' dnf';

                var infoText = '';
                if (s.dnf) {
                    infoText = 'DNF';
                } else if (s.finishTime) {
                    infoText = s.finishTime;
                } else {
                    infoText = 'L' + (s.lap || 1);
                }

                var div = document.createElement('div');
                div.className = classes;
                div.innerHTML =
                    '<span class="lb-pos">' + pos + '</span>' +
                    '<span class="lb-name">' + escapeHtml(s.name) + '</span>' +
                    '<span class="lb-info">' + infoText + '</span>';
                elements.lbEntries.appendChild(div);
            });
        },

        checkpointHit: function(data) {
            if (elements.checkpointText) {
                elements.checkpointText.textContent = 'CHECKPOINT ' + data.current + '/' + data.total;
            }
            tempShow(elements.checkpointFlash, 900);
        },

        newLap: function(data) {
            if (elements.lapText) {
                elements.lapText.textContent = 'VOLTA ' + data.lap + '/' + data.totalLaps;
            }
            if (elements.lapTime) {
                elements.lapTime.textContent = data.lastLapTime || '';
            }
            tempShow(elements.lapBanner, 2500);
        },

        bestLap: function(data) {
            actions.notify({
                message: 'Melhor volta: ' + data.name + ' - ' + data.time,
                type: 'info',
                duration: 4000
            });
        },

        playerFinished: function(data) {
            actions.notify({
                message: data.name + ' terminou em ' + data.position + 'o - ' + data.time,
                type: 'info',
                duration: 5000
            });
        },

        personalFinish: function(data) {
            if (elements.finishPosition) {
                elements.finishPosition.textContent = data.position + getPositionSuffix(data.position);
            }
            if (elements.finishTime) {
                elements.finishTime.textContent = data.time;
            }
            tempShow(elements.finishBanner, 4000);
        },

        dnf: function(data) {
            if (elements.finishPosition) {
                elements.finishPosition.textContent = 'DNF';
                elements.finishPosition.style.color = '#ff3a5e';
            }
            if (elements.finishTime) {
                elements.finishTime.textContent = 'TEMPO ESGOTADO';
            }
            tempShow(elements.finishBanner, 4000);
        },

        raceResults: function(data) {
            hideElement(elements.hud);
            hideElement(elements.positionBadge);
            hideElement(elements.leaderboard);
            hideElement(elements.finishBanner);

            if (elements.resultsTrack) {
                elements.resultsTrack.textContent = data.trackName || '';
            }

            if (elements.resultsList) {
                elements.resultsList.innerHTML = '';

                var results = data.results || [];
                results.forEach(function(r) {
                    var classes = 'result-entry ' + getPositionClass(r.position);
                    if (r.dnf) classes += ' dnf';

                    var div = document.createElement('div');
                    div.className = classes;
                    div.innerHTML =
                        '<span class="result-pos">' + r.position + getPositionSuffix(r.position) + '</span>' +
                        '<span class="result-name">' + escapeHtml(r.name) + '</span>' +
                        '<span class="result-time">' + r.time + '</span>' +
                        '<span class="result-prize">' + (r.prize > 0 ? '+$' + r.prize.toLocaleString() : '-') + '</span>';
                    elements.resultsList.appendChild(div);
                });
            }

            showElement(elements.results);
        },

        ghostMode: function(data) {
            if (data.active) {
                showElement(elements.ghostIndicator);
            } else {
                hideElement(elements.ghostIndicator);
            }
        },

        raceInvite: function(data) {
            if (inviteTimeout) clearTimeout(inviteTimeout);

            if (elements.inviteTrack) {
                elements.inviteTrack.textContent = data.trackName;
            }
            if (elements.inviteDetails) {
                var feeText = data.entryFee > 0 ? '<span>$' + data.entryFee.toLocaleString() + '</span>' : '<span>GRATIS</span>';
                elements.inviteDetails.innerHTML = 'Host: ' + escapeHtml(data.hostName) + ' | Taxa: ' + feeText;
            }

            if (elements.inviteBtnAccept) {
                elements.inviteBtnAccept.onclick = function() {
                    hideElement(elements.invite);
                    // O jogador precisa usar o menu para entrar
                    actions.notify({ message: 'Use /corrida para entrar na corrida!', type: 'info', duration: 5000 });
                };
            }
            if (elements.inviteBtnDecline) {
                elements.inviteBtnDecline.onclick = function() {
                    hideElement(elements.invite);
                };
            }

            showElement(elements.invite);

            inviteTimeout = setTimeout(function() {
                hideElement(elements.invite);
            }, 15000);
        },

        raceCancelled: function(data) {
            actions.hideAll();
            actions.notify({
                message: data.reason || 'Corrida cancelada!',
                type: 'error',
                duration: 5000
            });
        },

        hideAll: function() {
            hideElement(elements.hud);
            hideElement(elements.positionBadge);
            hideElement(elements.leaderboard);
            hideElement(elements.countdown);
            hideElement(elements.lobby);
            hideElement(elements.results);
            hideElement(elements.invite);
            hideElement(elements.checkpointFlash);
            hideElement(elements.ghostIndicator);
            hideElement(elements.lapBanner);
            hideElement(elements.finishBanner);
            if (countdownInterval) clearInterval(countdownInterval);
        },

        notify: function(data) {
            if (!elements.notifyContainer) return;

            var div = document.createElement('div');
            div.className = 'race-notify-item ' + (data.type || 'info');
            div.textContent = data.message;
            elements.notifyContainer.appendChild(div);

            setTimeout(function() {
                div.style.opacity = '0';
                div.style.transition = 'opacity 0.3s ease';
                setTimeout(function() {
                    if (div.parentNode) div.parentNode.removeChild(div);
                }, 300);
            }, data.duration || 4000);
        }
    };

    // --------------------------------------------------------
    // ESCAPE HTML
    // --------------------------------------------------------
    function escapeHtml(text) {
        if (!text) return '';
        var div = document.createElement('div');
        div.appendChild(document.createTextNode(text));
        return div.innerHTML;
    }

    // --------------------------------------------------------
    // NUI MESSAGE HANDLER
    // --------------------------------------------------------
    window.addEventListener('message', function(event) {
        var data = event.data;
        if (!data || !data.action) return;

        // only handle race actions
        if (!actions[data.action]) return;

        actions[data.action](data);
    });

    // --------------------------------------------------------
    // NUI CALLBACKS
    // --------------------------------------------------------
    function postAction(type, extra) {
        var payload = { type: type };
        if (extra) {
            for (var k in extra) payload[k] = extra[k];
        }
        $.post('http://vrp/race_action', JSON.stringify(payload));
    }

    // --------------------------------------------------------
    // INIT DOM
    // --------------------------------------------------------
    function createRaceDOM() {
        var container = document.createElement('div');
        container.id = 'race-container';
        container.innerHTML = [
            // HUD
            '<div id="race-hud" class="race-hud">',
            '  <div class="race-hud-main">',
            '    <div class="hud-segment">',
            '      <span class="hud-label">Posicao</span>',
            '      <span id="hud-position-inline" class="hud-value position p1">1<span class="hud-sub">o</span></span>',
            '    </div>',
            '    <div class="hud-segment">',
            '      <span class="hud-label">Velocidade</span>',
            '      <span id="hud-speed" class="hud-value speed">0<span class="unit"> KM/H</span></span>',
            '    </div>',
            '    <div class="hud-segment">',
            '      <svg width="90" height="50" viewBox="0 0 90 50">',
            '        <path class="speed-arc-track" d="M10,45 A35,35 0 0,1 80,45" />',
            '        <path id="speed-arc-fill" class="speed-arc-fill" d="M10,45 A35,35 0 0,1 80,45"',
            '              stroke-dasharray="126" stroke-dashoffset="126" />',
            '      </svg>',
            '    </div>',
            '    <div class="hud-segment">',
            '      <span class="hud-label">Tempo</span>',
            '      <span id="hud-timer" class="hud-value timer">00:00.000</span>',
            '    </div>',
            '    <div class="hud-segment">',
            '      <span class="hud-label">Volta</span>',
            '      <span id="hud-lap" class="hud-value">1/1</span>',
            '    </div>',
            '    <div class="hud-segment">',
            '      <span class="hud-label">CP</span>',
            '      <span id="hud-checkpoint" class="hud-value">0/0</span>',
            '    </div>',
            '  </div>',
            '</div>',

            // Position Badge
            '<div id="race-position-badge" class="race-position-badge">',
            '  <span id="position-number" class="position-number">1</span>',
            '  <span id="position-suffix" class="position-suffix">o</span>',
            '  <span id="position-total" class="position-total">de 1</span>',
            '</div>',

            // Leaderboard
            '<div id="race-leaderboard" class="race-leaderboard">',
            '  <div class="lb-header">CLASSIFICACAO</div>',
            '  <div id="lb-entries"></div>',
            '</div>',

            // Countdown
            '<div id="race-countdown" class="race-countdown">',
            '  <span id="countdown-number" class="countdown-number"></span>',
            '</div>',

            // Lobby
            '<div id="race-lobby" class="race-lobby">',
            '  <div class="lobby-icon">',
            '    <svg viewBox="0 0 24 24"><path d="M12 2L2 7l10 5 10-5-10-5zM2 17l10 5 10-5M2 12l10 5 10-5"/></svg>',
            '  </div>',
            '  <div class="lobby-title">CORRIDA</div>',
            '  <div id="lobby-track-name" class="lobby-track-name">-</div>',
            '  <div class="lobby-info-grid">',
            '    <div class="lobby-info-item">',
            '      <span class="lobby-info-label">Taxa</span>',
            '      <span id="lobby-fee" class="lobby-info-value fee">$0</span>',
            '    </div>',
            '    <div class="lobby-info-item">',
            '      <span class="lobby-info-label">Jogadores</span>',
            '      <span id="lobby-player-count" class="lobby-info-value">0/12</span>',
            '    </div>',
            '    <div class="lobby-info-item">',
            '      <span class="lobby-info-label">Voltas</span>',
            '      <span id="lobby-laps" class="lobby-info-value">1</span>',
            '    </div>',
            '    <div class="lobby-info-item">',
            '      <span class="lobby-info-label">Checkpoints</span>',
            '      <span id="lobby-checkpoints" class="lobby-info-value">0</span>',
            '    </div>',
            '  </div>',
            '  <div class="lobby-players">',
            '    <div class="lobby-players-title">Pilotos</div>',
            '    <div id="lobby-player-list" class="lobby-player-list"></div>',
            '  </div>',
            '  <div class="lobby-actions">',
            '    <button id="lobby-btn-start" class="lobby-btn start">INICIAR</button>',
            '    <button id="lobby-btn-leave" class="lobby-btn leave">SAIR</button>',
            '  </div>',
            '</div>',

            // Results
            '<div id="race-results" class="race-results">',
            '  <div class="results-panel">',
            '    <div class="results-header">',
            '      <div class="results-trophy">&#127942;</div>',
            '      <div class="results-title">RESULTADO FINAL</div>',
            '      <div id="results-track" class="results-track">-</div>',
            '    </div>',
            '    <div id="results-list" class="results-list"></div>',
            '    <button id="results-close" class="results-close">FECHAR</button>',
            '  </div>',
            '</div>',

            // Invite Toast
            '<div id="race-invite" class="race-invite">',
            '  <div class="invite-header">',
            '    <div class="invite-flag">',
            '      <svg viewBox="0 0 24 24"><path d="M4 15s1-1 4-1 5 2 8 2 4-1 4-1V3s-1 1-4 1-5-2-8-2-4 1-4 1zM4 22v-7"/></svg>',
            '    </div>',
            '    <span class="invite-title">NOVA CORRIDA</span>',
            '  </div>',
            '  <div id="invite-track" class="invite-track">-</div>',
            '  <div id="invite-details" class="invite-details">-</div>',
            '  <div class="invite-actions">',
            '    <button id="invite-btn-accept" class="invite-btn accept">VER</button>',
            '    <button id="invite-btn-decline" class="invite-btn decline">IGNORAR</button>',
            '  </div>',
            '</div>',

            // Checkpoint Flash
            '<div id="checkpoint-flash" class="checkpoint-flash">',
            '  <span id="checkpoint-text" class="checkpoint-text">CHECKPOINT</span>',
            '</div>',

            // Ghost Mode Indicator
            '<div id="ghost-indicator" class="ghost-indicator">',
            '  <div class="ghost-dot"></div>',
            '  <span class="ghost-text">GHOST MODE</span>',
            '</div>',

            // Lap Banner
            '<div id="lap-banner" class="lap-banner">',
            '  <span id="lap-text" class="lap-text">VOLTA 2/3</span>',
            '  <span id="lap-time" class="lap-time">01:23.456</span>',
            '</div>',

            // Finish Banner
            '<div id="finish-banner" class="finish-banner">',
            '  <div class="finish-content">',
            '    <span id="finish-position" class="finish-position">1o</span>',
            '    <span class="finish-label">LUGAR</span>',
            '    <span id="finish-time" class="finish-time">00:00.000</span>',
            '  </div>',
            '</div>',

            // Notify Container
            '<div id="race-notify-container" class="race-notify-container"></div>'

        ].join('\n');

        document.body.appendChild(container);

        // load CSS
        var link = document.createElement('link');
        link.rel = 'stylesheet';
        link.href = 'races.css';
        document.head.appendChild(link);

        // init element refs
        initElements();

        // button handlers
        if (elements.lobbyBtnStart) {
            elements.lobbyBtnStart.addEventListener('click', function() {
                postAction('startRace');
            });
        }
        if (elements.lobbyBtnLeave) {
            elements.lobbyBtnLeave.addEventListener('click', function() {
                postAction('leaveRace');
                actions.hideAll();
            });
        }
        if (elements.resultsClose) {
            elements.resultsClose.addEventListener('click', function() {
                hideElement(elements.results);
            });
        }
    }

    // --------------------------------------------------------
    // INIT ON LOAD
    // --------------------------------------------------------
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', createRaceDOM);
    } else {
        createRaceDOM();
    }

})();
